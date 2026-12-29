extends "res://tests/qa/pt10/pu_newcomer.gd"
## QA AUDIT_11, point 5: the first hour of somebody who has never played, by the clock on HIS wall: seconds of play (physics frames; reading
## time is not in it) stand before every line. At minute 5, 20 and 60 of play the whole screen is written down, the goal, what he has and where
## he is; and every stretch over 90 s in which no new sentence, goal or prompt came is listed at the end. talks/seed/preset/days as pu_newcomer.
var f0 := -1
var marks := [5, 10, 20, 30, 45, 60, 90]
var last_new := 0
var quiet: Array = []
var last_prompt := ""
var last_g := ""


func wall() -> float:
	if f0 < 0:
		f0 = Engine.get_physics_frames()
	return float(Engine.get_physics_frames() - f0) / float(Engine.physics_ticks_per_second)


func say(t: String) -> void:
	var s := int(wall())
	print("[wall %02d:%02d]" % [s / 60, s % 60])
	while not marks.is_empty() and s >= int(marks[0]) * 60:
		var m: int = marks.pop_front()
		print("[MARK %d min] clock %s | %s | step '%s' | goal '%s' %s | hp %d purse %d | quests %s\n[MARK]   screen: %s\n[MARK]   things %s" % [m, p.clock_str(), p.place(), step(), p.goal(), str(goal_at()), roundi(p.v.player_actor.hp), p.purse(), str(p.quests()).left(500), " | ".join(on_screen()).left(1500), str(p.items().keys()).left(700)])
	super.say(t)


func keep(how: String) -> int:
	var n := super.keep(how)
	var now := int(wall())
	if n > 0 or p.goal() != last_g or p.hud_prompt() != last_prompt:
		if now - last_new > 90:
			quiet.append("%02d:%02d to %02d:%02d (%d s), %s, %s, then: %s" % [last_new / 60, last_new % 60, now / 60, now % 60, now - last_new, p.clock_str(), p.place(), how])
			print("[quiet] %s" % quiet.back())
		last_new = now
		last_g = p.goal()
		last_prompt = p.hud_prompt()
	return n


## Out in the country he goes by the roads right up to whom he looks for, and round what stands in his way (a low wall held the older driver
## for three hours of the clock in Fenothas; a person walks round it).
func follow(stop := 1.4) -> bool:
	var at := goal_at()
	if at == Vector3.INF or p.v.world.region == null or ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(Vector2(at.x, at.z)):
		return await super.follow(stop)
	for _k in 4:
		at = goal_at()
		if at == Vector3.INF:
			return false
		await travel(at, stop, 600.0, func() -> void: keep("on the road"))
		var h := p.v.player_actor.global_position
		if goal_at() != Vector3.INF and Vector2(goal_at().x - h.x, goal_at().z - h.z).length() < stop + 1.5:
			p.look_at(goal_at())
			await p.idle(0.8)
			return true
	return false

extends SceneTree
## Cloud WE, a driver and no gate: what the road's people do when a beast of the wild stands 10 m from them (docs/cloud/we/fear.md), by day and by
## night. He stands 30 m off in the country; the beast is raised (HARNESS: WildMonsters.raise_at) beside the nearest party; 20 s are watched.
## godot --headless --fixed-fps 60 --path game --script res://tests/we/we_fear_try.gd -- [seed=5] [beast=wolf]

const QP := preload("res://tests/qa/qa_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")
var p: Variant = null
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var o := {"seed": "5", "beast": "wolf"}
	for a: String in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	p = QP.new(self, "we_fear_try")
	if not await p.boot(false, "old_empire", int(o["seed"]), {}):
		print("no journey")
		quit(1)
		return
	v = p.v
	var rl := ValleyLife.of(v).provider("roadlife") as RoadLife
	for hour: float in [10.0, 18.5, 23.0]:
		ValleyOrientation.pass_minutes(v, int(fposmod(hour - WildEncounters.hour_of(v), 24.0) * 60.0))
		v.set_live_weather("clear")
		await p.frames(30)
		var rows := rl.parties_near(v, Vector3.ZERO, 900.0).filter(func(r: Dictionary) -> bool: return not bool(WildEncounters.town_at(v, r["pos"])["in_town"]))
		if rows.is_empty():
			print("TRY %.1f: nobody on any road within 900 m" % hour)
			continue
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["sid"]) < String(b["sid"]))
		for n in mini(3, rows.size()):
			var r: Dictionary = rows[n * rows.size() / 3]
			var sid := String(r["sid"])
			var at: Vector3 = r["pos"]
			LJ.stand(v, at + Vector3(0.0, 0.0, 30.0), at)
			await p.frames(60)
			await p.set_down()
			var q := rl.party(sid)
			if q.is_empty():
				print("TRY %.1f: %s is gone" % [hour, r["kind"]])
				continue
			at = q["pos"]
			var b := v.world.wild_monsters.raise_at(String(o["beast"]), 1, LJ.ground(v, at + Vector3(10.0, 0.0, 0.0)), 9000 + n + int(hour * 10.0)) as WildBestiary
			await p.frames(5)
			print("TRY %.1f: %s (%s, %d people, lantern %s) at %s; beast raised %s, at_hand %s" % [hour, q["kind"], q["state"], q["people"], q.get("lantern"), at.snappedf(0.1), b != null, WildBestiary.at_hand(v, at, 25.0)])
			for s in 16:
				if s == 6 and b != null:
					v.world.wild_monsters.send_away(b)
					b = null
				await p.frames(180)
				q = rl.party(sid)
				if s < 2 or s % 2 == 1:
					print("    %2d s: %s" % [(s + 1) * 3, "%s, %.1f m from where it was, beast %s" % [q["state"], (q["pos"] as Vector3).distance_to(at), "%.1f m off" % b.nearest_m(q["pos"]) if b != null else "gone"] if not q.is_empty() else "not on the road"])
	await p.finish()
	quit(0)

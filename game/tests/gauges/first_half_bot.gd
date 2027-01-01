extends SceneTree
## How hard is the first half of Hollowbone, down to where Wilkin is, for somebody new: what the journey gave him, Ser Aldric's one
## lesson (the guard up when the blow comes, a cut when it is past), nothing drunk, no blow landed by the harness. By keys and mouse.
##   godot --headless --fixed-fps 60 --path game --script res://tests/gauges/first_half_bot.gd -- [seeds=1,2,3] [style=guard|mash|parry] [react=0.3] [max_s=420]
## One line a try (TRY {json}) and FIRST HALF: down there and the way out clear, fallen, or out of time, of so many.
## react: how long a tell must have been on show before he answers it.

const EYES := preload("res://tests/gauges/fun_eyes.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")

var opt := {"seeds": "1,2,3,4,5,6,7,8,9,10", "style": "guard", "react": "0.3", "max_s": "420", "preset": "old_empire"}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	_run.call_deferred()


func _run() -> void:
	var ends := {}
	var n := 0
	for sd: String in String(opt.seeds).split(",", false):
		var r := await _try(int(sd))
		ends[r.end] = int(ends.get(r.end, 0)) + 1
		n += 1
		print("TRY " + JSON.stringify(r))
	print("FIRST HALF (%s): %s of %d" % [opt.style, ends, n])
	_done(ends, n)


func _done(_ends: Dictionary, _n: int) -> void:
	quit(0)


func _try(sd: int) -> Dictionary:
	var p := EYES.new(self, "half")
	process_frame.connect(p._frame)                 # its own seconds run from here on
	var tmp := OS.get_user_data_dir().path_join("first_half")
	DirAccess.make_dir_recursive_absolute(tmp)
	FD.rooms = RoomsSwitch.NEW_JOURNEYS		# (as a player gets it: the Flagon as the town's own hall, one word at its door)
	var la: RealmLauncher = FD.make_launcher(self, tmp, "half")
	FlagonDoor.one_verb = true
	await p.wait_frames(4)
	FD.wizard_journey(la, String(opt.preset), sd, 0, "culture_kin")
	await p.wait_frames(40)
	var v := la.active_world as LivingValley
	p.v = v
	p.j = {"ok": true, "launcher": la, "v": v, "tmp": tmp}
	p.t0_tick = p.tick()
	var o := ValleyOrientation.of(v)
	if ValleyOrientation.is_asking(v):
		o._choice._choose("told")
	elif o.line().offer_pending(0):
		o.choose("begin")
	await p.wait_frames(30)
	v.action_toggle_dungeon()
	await p.wait_frames(60)
	var boy := ValleyWilkin.of(v)
	var b := v.world.dungeon_bestiary
	var door := ValleyWilkin.refuge(v)
	var goal: Vector3 = door.call(&"outside") if door != null else boy.spot(v)
	var a := v.player_actor
	var out := {"seed": sd, "form": "door" if door != null else "open", "hp0": roundi(a.hp), "fights": [], "end": "out of time"}
	var t0: float = p.sim_s
	var stuck := 0
	while p.sim_s - t0 < float(opt.max_s):
		if a.is_down() or a.dead or a.downed_t >= 0.0:
			out.end = "fallen"
			break
		var there := a.global_position.distance_to(goal) < 2.5
		if there and boy.way_clear(v):
			out.end = "down there"
			break
		if _near_awake(b, a.global_position):
			var d: Dictionary = await p.duel(String(opt.style), 60.0, "half", 14.0, float(opt.react))
			(out.fights as Array).append([d.get("kills", 0), d.hp0, d.hp1, snappedf(float(d.secs), 0.1)])
			if int(d.get("swings", 0)) > 0 or bool(d.downed):
				continue
		var to := goal if not there else _who_bars(b, door, boy)
		var way := b.paths.way(b.world_to_cell(a.global_position), b.world_to_cell(to))
		var next := to
		for c: Vector3 in way:
			next = b.cell_to_world(c)
			if Vector2(next.x - a.global_position.x, next.z - a.global_position.z).length() > 1.8:
				break
		var was := a.global_position
		await p.walk_keys(next, 0.6, 3.0)
		stuck = stuck + 1 if a.global_position.distance_to(was) < 0.2 else 0
		if stuck > 12:
			out.end = "stuck"
			out["at"] = [a.global_position, next, goal]
			break
	out["hp"] = roundi(a.hp)
	out["s"] = roundi(p.sim_s - t0)
	process_frame.disconnect(p._frame)
	la.queue_free()
	await process_frame
	await process_frame
	return out


func _near_awake(b: DungeonBestiary, at: Vector3) -> bool:
	return b.occupants.any(func(r: Dictionary) -> bool: return bool(r.alive) and bool(r.awake) and b.cell_to_world(r.cell).distance_to(at) < 12.0)


## One of those who still keep the way out, the nearest to the door.
func _who_bars(b: DungeonBestiary, door: Node3D, boy: ValleyWilkin) -> Vector3:
	var at := boy.root.global_position if boy.root != null else b.world_base
	var best := at
	var bd := INF
	for r: Dictionary in b.occupants:
		if not bool(r.alive) or bool(r.get("db_seated", false)) or door != null and not ((door.get(&"at") as Dictionary).get("back", []) as Array).has(String(r.room_id)):
			continue
		var w := b.cell_to_world(r.cell)
		if w.distance_to(at) < bd:
			bd = w.distance_to(at)
			best = w
	return best

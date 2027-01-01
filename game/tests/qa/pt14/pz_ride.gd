extends "res://tests/qa/pt10/pu_saves.gd"
## QA AUDIT_13: one ride by keys (the lead's order of 29 December): W held, the mouse on the road's own line, there and back over the two nearest
## country bridges and fords of this seed (the letter's (127, -594) and (-39, -825) are another world's), and along and over the river by (-116, 30). HARNESS: the horse given, set down
## in the saddle before each. For each tick: does she get on, is she on the deck, in the water, swimming, held by the world? A STOP is half
## a second under 0.4 m/s with W down: where, on what, and what stands before her. spot=bridge|ford|river|all. on=foot walks it. seed=N
const SPOTS := {"bridge": Vector2(127, -594), "ford": Vector2(-39, -825), "river": Vector2(-116, 30)}
var spot := "all"
var foot := false
var stops := 0


func r_(t: String) -> void:
	print("[ride] %s | %s | %s" % [p.clock_str(), p.place(), t])


## The road's line nearest `c`, 55 m to either side, and the metres it passes `c` by.
func line_by(c: Vector2) -> Array:
	var dz: RegionDesign = w.region.design
	var best := PackedVector2Array()
	var bi := 0
	var bd := INF
	for id: String in dz.road_splines:
		var sp: PackedVector2Array = dz.road_splines[id]
		for i in sp.size():
			if sp[i].distance_to(c) < bd:
				bd = sp[i].distance_to(c)
				best = sp
				bi = i
	var out := PackedVector2Array([best[bi]])
	for dir: int in [-1, 1]:
		var len_ := 0.0
		var i := bi
		while len_ < 55.0 and i + dir >= 0 and i + dir < best.size():
			len_ += best[i].distance_to(best[i + dir])
			i += dir
			if dir < 0:
				out.insert(0, best[i])
			else:
				out.append(best[i])
	return [out, bd]


func body3() -> Node3D:
	return ValleyMounts.of(p.v).body(0) if not foot else p.v.player_actor


## What stands before HER feet (the rider's rays go over a low wall): knee, chest and a fan of 25 degrees, 3.5 m.
func before(q: Vector3, to: Vector3) -> String:
	var out: Array = []
	var sp := p.v.get_world_3d().direct_space_state
	var no: Array[RID] = [p.v.player_actor.get_rid()]
	for deg: float in [0.0, 25.0, -25.0]:
		var d := Vector3(to.x - q.x, 0, to.z - q.z).normalized().rotated(Vector3.UP, deg_to_rad(deg))
		for h: float in [0.25, 0.6, 1.1]:
			var r := PhysicsRayQueryParameters3D.create(q + Vector3(0, h, 0), q + Vector3(0, h, 0) + d * 3.5, 0xFFFFFFFF, no)
			var hit := sp.intersect_ray(r)
			if not hit.is_empty():
				out.append("%d deg h%.2f: %s/%s at %.1f m" % [deg, h, (hit.collider as Node).get_parent().name, (hit.collider as Node).name, (hit.position as Vector3).distance_to(r.from)])
	return "NOTHING before her" if out.is_empty() else "; ".join(out)


func along(name_: String, pts: PackedVector2Array) -> void:
	var m := ValleyMounts.of(p.v)
	await down(ground(pts[0]))
	if not foot and not m.is_mounted(0):
		r_("%s: HARNESS mounts him: %s" % [name_, str(m.mount(0))])
		await p.idle(2.5)
	var k := 1
	var seen := {}
	var swam := 0
	var held := 0
	var n := 0
	var slow_n := 0
	var went := false
	var rows: Array = []
	var last := body3().global_position
	var win: Array = []
	var low := INF
	var hi := -INF
	p.raw_key(KEY_W, true)
	var t := Engine.get_physics_frames()
	while k < pts.size() and Engine.get_physics_frames() - t < 60 * 90:
		var q := body3().global_position
		while k < pts.size() and Vector2(q.x, q.z).distance_to(pts[k]) < 3.0:
			k += 1
		if k >= pts.size():
			break
		p.look_at(Vector3(pts[k].x, 0, pts[k].y))
		await physics_frame
		n += 1
		q = body3().global_position
		win.append(q)
		if win.size() > 30:
			win.pop_front()
		went = went or (win.size() == 30 and (win[0] as Vector3).distance_to(q) > 1.0)
		held += int(w.is_held(p.v.player_actor))
		var kind := String(m.ground_kind(q))
		seen[kind] = int(seen.get(kind, 0)) + 1
		var wl := w.water_level_at(q.x, q.z)
		var deep := wl - q.y if is_finite(wl) else -9.0
		swam += int(p.v.player_actor.is_swimming)
		low = minf(low, q.y)
		hi = maxf(hi, q.y)
		if n % 45 == 0:
			rows.append("(%d,%d) y %.1f ground %.1f water %.1f %s %.1fm/s" % [q.x, q.z, q.y, w.ground_y_at(q.x, q.z), deep, kind, (win[0] as Vector3).distance_to(q) / 0.5])
		if win.size() == 30 and went and (win[0] as Vector3).distance_to(q) < 0.2:
			stops += 1
			slow_n += 1
			r_("%s: STOP at (%.1f, %.1f, %.1f), %s, water %.2f over her feet, held %s, mounted %s: %s" % [name_, q.x, q.y, q.z, kind, deep, w.is_held(p.v.player_actor), m.is_mounted(0), before(q, Vector3(pts[k].x, 0, pts[k].y))])
			win.clear()
			if p.v._is_any_modal_open():
				r_("   a page stands: %s" % p.panel())
				await p.close_all()
				p.raw_key(KEY_W, true)
			if slow_n > 5:
				p.raw_key(KEY_W, false)
				break
			var side := 35.0 * (1.0 if slow_n % 2 == 1 else -1.0)                     # as a rider does: a turn aside for a second
			for _i in 60:
				p.look_at(q + Vector3(pts[k].x - q.x, 0, pts[k].y - q.z).rotated(Vector3.UP, deg_to_rad(side)))
				await physics_frame
	p.raw_key(KEY_W, false)
	var s := (Engine.get_physics_frames() - t) / 60.0
	r_("%s: %s in %.1f s, %d stops, swam %d ticks, held %d, y %.1f to %.1f, under her %s || %s" % [name_, "THROUGH" if k >= pts.size() else "NOT THROUGH, %d of %d points" % [k, pts.size()], s, slow_n, swam, held, low, hi, str(seen), " ; ".join(rows)])


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("spot="):
			spot = s.trim_prefix("spot=")
		elif s == "on=foot":
			foot = true
	p = PT.new(self, "pz_ride")
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, int(fposmod(10.0 - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS: ten in the morning
	await p.idle(2.0)
	await p.close_all()
	w = p.v.world
	if not foot:
		await mount_home()
	var spots := {}
	var dz: RegionDesign = w.region.design
	for g: Array in [["bridge", dz.plan.get("bridges", [])], ["ford", dz.plan.get("fords", [])]]:             # this seed's own, the two nearest of each
		var li: Array = g[1]
		r_("%d %ss in the plan: %s" % [li.size(), g[0], str(li.map(func(x: Dictionary) -> Vector2: return x["pos"])).left(400)])
		li = li.duplicate()
		li.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return (x["pos"] as Vector2).length() < (y["pos"] as Vector2).length())
		for i in mini(2, li.size()):
			spots["%s %d" % [g[0], i + 1]] = li[i]["pos"]
	spots["river"] = SPOTS["river"]
	for id: String in spots:
		if spot != "all" and not id.begins_with(spot):
			continue
		var c: Vector2 = spots[id]
		var row := line_by(c)
		var pts: PackedVector2Array = row[0]
		r_("%s: the road passes it by %.0f m; decks here: %s; water level %.1f, ground %.1f" % [id, row[1], str(w.landscape.get(&"_has_decks")), w.water_level_at(c.x, c.y), w.ground_y_at(c.x, c.y)])
		if row[1] < 30.0:
			await along(id + ", there", pts)
			pts.reverse()
			await along(id + ", back", pts)
		if id == "river" or row[1] >= 30.0:                              # no road: straight through the named point, both ways across and along
			for d: Vector2 in [Vector2(1, 0), Vector2(0, 1)]:
				var li := PackedVector2Array()
				for i in range(-8, 9):
					li.append(c + d * i * 4.0)
				await along("%s, straight %s" % [id, "west to east" if d.x > 0 else "north to south"], li)
	print("[ride] stops %d; errors %d %s" % [stops, p.trap.count, str(p.trap.lines).left(900)])
	print("[ride] DONE")
	quit(0)

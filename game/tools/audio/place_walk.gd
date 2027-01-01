extends "res://tools/audio/town_walk.gd"
## The walk of town_walk.gd through the places that are no town, by the same rule: a quiet bed and few things one can point at.
##
##   REALM_REGION=1 REALM_WORLD_SOUND=1 godot --headless --path game --script res://tools/audio/place_walk.gd -- town=wood out=DIR [secs=600] [seed=11] [weather=rain]
##   town: wood (the country's widest wood, from eleven at night), hamlet (its smallest settlement with a street, from half past
##   eleven in the morning), ride (along a road of the country in the saddle, from two in the afternoon), shore (dry land
##   by a lake, in the morning: an inland country has no sea, biome_tour.gd says so, and no player meets those coasts), hall (the barrow of Belorgard: its king's hall, he fights; the harness gives his health back)
##   or delve (the same barrow, room after room from its stair to the room before the king, by the ways its dwellers know; he fights who comes and stands in each room)
##   writes what town_walk.gd writes; tools/audio_synth/town_report.py sums them and says what covers what
##
## The harness sets him down there. He walks by the keys; where he hangs on a bank or a trunk it sets him down at the next place (`carried`, and a mark).

const WOODS := ["deepwood", "mixed_forest", "pine_upland", "birch_hills", "taiga", "witchwood", "jungle"]
const SHORES := ["coastal_cliffs", "salt_marsh", "archipelago", "river_delta", "mangrove", "lakeland"]      # (the first five in no country yet)
const ROUND_M := 42.0

var _what := ""
var _row0 := Vector3.ZERO                 # where the ride begins: half way, in the open country


func _first_hour() -> float:
	return {"wood": 23.0, "hamlet": 11.5, "ride": 14.0, "shore": 9.0}.get(args["town"], 12.0)


func _has_evening() -> bool:
	return false


func _way() -> Array:
	match String(args["town"]):
		"wood":
			return _wide(WOODS)
		"shore":
			return _wide(SHORES, true)
		"hamlet":
			return _hamlet()
		"ride":
			return _road()
		"hall", "delve":
			return [["the barrow's mouth", v.world.world_pos(Vector3(v.world.anchors.get("barrow_mouth", v.world.anchors.dungeon_portal)))]]
	return []


## A round in the widest stretch of the first of these lands that the country has: the middle of the cell whose neighbours are most like it.
## With `wet` the one with water on its one side and land on its other.
func _wide(lands: Array, wet := false) -> Array:
	if v.world.region == null:
		print("WALK: no country (REALM_REGION=1)")
		return []
	var d: RegionDesign = v.world.region.design
	var e := d.extent()
	var step := 48.0 if not wet else 24.0
	var best := {}
	var x := e.position.x + step
	while x < e.end.x - step:
		var z := e.position.y + step
		while z < e.end.y - step:
			var b := d.biome_at(x, z)
			if lands.has(b) and d.sample_height(x, z) > d.water_at(x, z) + 0.5:
				var same := 0
				for o: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1)]:
					if wet:
						same += int(d.water_at(x + o.x * 30.0, z + o.y * 30.0) > d.sample_height(x + o.x * 30.0, z + o.y * 30.0) + 0.3)
					else:
						same += int(d.biome_at(x + o.x * step, z + o.y * step) == b)
				same = same if not wet else (same if same <= 4 else 0)
				if not best.has(b) or same > int((best[b] as Array)[1]):
					best[b] = [Vector2(x, z), same]
			z += step
		x += step
	for b: String in lands:
		if best.has(b):
			var at: Vector2 = best[b][0]
			_what = b
			print("WALK %s: %s at %s, %d of 8 neighbours %s" % [args["town"], b, at, best[b][1], "under water" if wet else "the same"])
			var rows: Array = [["its middle", Vector3(at.x, 0, at.y)]]
			for i in 7:
				var q := at + Vector2.from_angle(TAU * i * 2.0 / 7.0) * ROUND_M
				if wet and d.water_at(q.x, q.y) > d.sample_height(q.x, q.y):      # (not into the lake)
					continue
				rows.append(["over there", Vector3(q.x, 0, q.y)])
			return rows
	print("WALK %s: this country has none of %s" % [args["town"], lands])
	return []


func _hamlet() -> Array:
	var crowd := SettlementTalk.crowd_of(v)
	if crowd == null:
		return []
	for tw: SettlementCrowd.Town in crowd.towns:
		var n := (tw.rec["buildings"] as Array).size()
		if n >= 6 and (town == null or n < (town.rec["buildings"] as Array).size()):
			town = tw
	if town == null:
		return []
	var at: Vector2 = town.rec["pos"]
	print("WALK hamlet: %s '%s', %s, %d houses" % [town.rec.get("id"), town.rec.get("name", ""), town.rec.get("tier"), (town.rec["buildings"] as Array).size()])
	return [["its middle", Vector3(at.x + 3.0, 0, at.y + 3.0)]]


## The longest road of the country, there and back.
func _road() -> Array:
	if v.world.region == null:
		return []
	var longest := PackedVector2Array()
	var most := 0.0
	for rd: Dictionary in v.world.region.design.plan["roads"]:
		if bool(rd["basin"]):
			continue
		var line: PackedVector2Array = rd["points"]
		var m := 0.0
		for i in line.size() - 1:
			m += line[i].distance_to(line[i + 1])
		if m > most:
			most = m
			longest = line
	_row0 = Vector3(longest[longest.size() / 2].x, 0, longest[longest.size() / 2].y)
	print("WALK ride: a road of %.0f m, %d bends" % [most, longest.size()])
	var rows: Array = []
	var since := INF
	for i in longest.size():
		since += longest[i].distance_to(longest[maxi(i - 1, 0)])
		if since >= 24.0:
			since = 0.0
			rows.append(["the road", Vector3(longest[i].x, 0, longest[i].y)])
	var back := rows.duplicate()
	back.reverse()
	var h := rows.size() / 2
	return rows.slice(h) + back + rows.slice(0, h)      # (from half way to its end, all the way back, and out again)


## Nobody carries him home half way through: what he loses is given back at once.
func _whole() -> void:
	if is_instance_valid(v) and is_instance_valid(v.player_actor) and v.player_actor.vitals != null:
		v.player_actor.vitals.hp = v.player_actor.vitals.max_hp


## Horse and rider at `at`: he is set down there, she is brought, he gets on.
func _saddle(at: Vector3) -> void:
	var m := ValleyMounts.of(v)
	if m.is_mounted(0):
		m.dismount(0, true)
		await p.idle(0.3)
	LJ.stand(v, at)
	await p.idle(0.5)
	var hb := m.body(0)
	m._stand_by(hb, v.player_actor.global_position)
	for side: Vector3 in [Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
		LJ.stand(v, hb.global_position + side)
		await p.idle(0.4)
		if bool(m.mount(0).get("ok", false)):
			break
	await p.idle(1.5)
	print("WALK ride: in the saddle %s at %s" % [m.is_mounted(0), _here()])


func _settle() -> void:
	process_frame.connect(_whole)
	match String(args["town"]):
		"ride":
			var m := ValleyMounts.of(v)
			m.grant_horse(0, "bramble", "earned")
			m.choose(0, "saddle")
			await _saddle(_row0)
			if not m.is_mounted(0):
				_secs = 0.0                              # (a ride on foot is none)
		"delve":
			v.action_toggle_dungeon()
			await p.idle(4.0)
			_rooms = _delve_rooms()
			print("WALK delve: %d rooms %s" % [_rooms.size(), str(_rooms.map(func(r: Array) -> String: return String(r[0])))])
		"hall":
			v.action_toggle_dungeon()
			await p.idle(4.0)
			var bl := v.world.barrow.boss_live() if v.world.barrow != null else null
			if bl == null or bl.boss_rec().is_empty():
				print("WALK hall: nobody sits there")
				return
			_what = String(bl.card.name)
			v.world.teleport_player(v.player_actor, bl._centre_world())
			print("WALK hall: %s" % _what)
			await p.idle(2.0)


## No streets here: he goes straight. In the hall he fights whoever comes, and stands between.
func _go(to: Vector3) -> void:
	if town != null:
		await super(to)
		return
	if args["town"] == "delve":
		await _next_room()
		return
	if args["town"] == "hall":
		_mark("a fight")
		var till := _t + 24.0
		while _t < till and _t < _secs:
			await p.fight(4.0, _what)
			if p.nearest_foe(20.0).is_empty():
				await p.idle(2.0)
		return
	if args["town"] != "ride" and not p.nearest_foe(8.0).is_empty():
		_mark("a fight")
		await p.fight(20.0, "on the way")
	var left: float = await p.walk_keys(to, 2.0, 6.0 + Vector2(to.x, to.z).distance_to(_here()) / 2.0, args["town"] == "ride" and fposmod(_t, 120.0) < 50.0)
	if p.panel() != "":
		await p.close_all()
	if left > 4.0:
		carried += 1
		if args["town"] == "ride":
			if left > 14.0:                            # (a wall, a ditch: both are set down on the road again)
				_mark("set down on the road again")
				await _saddle(to)
			return
		_mark("set down farther on")                   # (step by step, as in a town, the wood's trunks are looked for at every step)
		LJ.stand(v, to)


var _rooms: Array = []                    # of the delve: [its name, a place on its floor], the nearest to the stair first
var _room := 0


## Every room of the barrow but the king's own, by the length of the way to it.
func _delve_rooms() -> Array:
	var here := v.world.barrow
	var best := v.world.dungeon_bestiary
	if here == null or best == null:
		return []
	var off: Vector3 = v.world.dungeon_built.get("local_off", Vector3.ZERO)
	var found: Array = []
	for id: String in here.found.rooms:
		if id == String(here.found.hall):
			continue
		var r: Dictionary = here.found.rooms[id]
		var mid := (Vector3(r.lo) + Vector3(r.hi)) * 0.5
		var at := v.world._dungeon_root.transform * ((Vector3(mid.x, float((r.lo as Vector3i).y), mid.z) + off) * ValleyWorld.S)
		var way := best.paths.way(best.world_to_cell(v.player_actor.global_position), best.world_to_cell(at))
		if way.size() > 1:
			found.append([id, best.cell_to_world(way[-1]), way.size()])
	found.sort_custom(func(a: Array, b: Array) -> bool: return int(a[2]) < int(b[2]))
	return found


## To the next room by the dwellers' own ways, fighting who comes; then he stands there some seconds. After the last one back to the first.
func _next_room() -> void:
	if _rooms.is_empty():
		_mark("no room")
		await p.idle(5.0)
		return
	var r: Array = _rooms[_room % _rooms.size()]
	_room += 1
	_mark("on the way to " + String(r[0]))
	var best := v.world.dungeon_bestiary
	var till := _t + 60.0
	while _t < till and _t < _secs and _here().distance_to(Vector2((r[1] as Vector3).x, (r[1] as Vector3).z)) > 1.5:
		if not p.nearest_foe(7.0).is_empty():
			_mark("a fight")
			await p.fight(20.0, "on the way")
			continue
		var way := best.paths.way(best.world_to_cell(v.player_actor.global_position), best.world_to_cell(r[1]))
		if way.size() < 2:
			break
		var left: float = await p.walk_keys(best.cell_to_world(way[mini(6, way.size() - 1)]), 0.7, 4.0)
		if p.panel() != "":
			await p.close_all()
		if left > 2.0:                                     # (a corner, a web: he is set down a step farther on)
			carried += 1
			v.world.teleport_player(v.player_actor, best.cell_to_world(way[mini(8, way.size() - 1)]) + Vector3(0, 0.05, 0))
	_mark("standing in " + String(r[0]))
	await p.idle(minf(8.0, maxf(0.0, _secs - _t)))


func _talk() -> bool:
	return true if town == null else await super()


func _beasts() -> PackedVector3Array:
	var out_ := super()
	var m := ValleyMounts.of(v)
	if m != null and m.is_mounted(0):
		out_.append(m.body(0).global_position)
	if v._in_dungeon and v.world.dungeon_bestiary != null:
		for o: Dictionary in v.world.dungeon_bestiary.occupants:
			out_.append(v.world.dungeon_bestiary.cell_to_world(o.cell))
	return out_


func _folk() -> Array:
	return [] if v._in_dungeon else super()

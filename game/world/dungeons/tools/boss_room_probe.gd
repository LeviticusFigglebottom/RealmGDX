extends SceneTree
## Can a great boss body pass the stairs, steps and doorways of its own room, and where can a hero stand and strike it
## without ever being reached? Measured in voxels, nothing is played.
##   godot --headless --path game --script res://world/dungeons/tools/boss_room_probe.gd -- [--seeds=3] [--only=lair,crypt]
## For each room of the three great bodies (barrow king, pillar troll, roost dragon), and for the six dungeons laid out by
## hand with the size of the boss that lives there:
##   body    share of the places the rules let it stand in (the cell and three either way) where the body as wide and as
##           high as it is has room; the same outside its room, as far as it follows (22 m); narrowest and lowest there
##   safe    places a hero stands on, by walking or by a jump (10 voxels), where no place of the boss lets it strike him
##           (MonsterAI measures in three dimensions, the hero's blow only flat, up to 1.8 m of height): how many of
##           them reach the boss with a sword, how many see it (a bow), and from which rooms of the level it can be shot
##   way     the last 16 m of the way in: how far down, how narrow, how low, and how far off he is first seen
## The numbers of the bodies are data/creatures/boss_*.json `stature` of lane creatures (2026-12-22).

const S := 1.0 / 16.0
const G := 4                       # cells between the places looked at
const BODIES := {
	"barrow_king": {kinds = ["barrow", "catacomb", "crypt"], r = 0.39, h = 2.36, front = 0.0},
	"pillar_troll": {kinds = ["cave", "mine", "lair", "beast_nest", "delve_hold"], r = 1.13, h = 2.47, front = 0.0},
	# (its stature is 12.8 m with the wings up: here only the trunk, 1.5 m to a side and 6.5 m high, the least it needs)
	"roost_dragon": {kinds = ["dragon_roost"], r = 1.5, h = 6.5, front = 9.0},
}
const MAN := {r = 0.4, h = 2.0, front = 0.0}
const REACH_M := 1.4               # DungeonBestiary: reach_m is held between 0.8 and 1.4
const HERO_R := 0.3
const STAND_OFF := 0.9
const SWORD_M := 2.0
const JUMP := 10
const FOLLOW_M := 22.0

var vol: VoxelVolume
var sz: Vector3i
var cols: Dictionary = {}          # Vector2i -> PackedInt32Array
var open: Array = []               # [lo, hi) of every door of the level: whoever stands before him has opened the way
var plant := ""
var jump := JUMP                   # --jump=N: he jumps as high as that


func _initialize() -> void:
	_run.call_deferred()


func _arg(n: String, d: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.substr(n.length() + 3)
	return d


func _run() -> void:
	var only := Array(_arg("only", "").split(",", false))
	var n := int(_arg("seeds", "3"))
	plant = _arg("plant", "")
	jump = int(_arg("jump", str(JUMP)))
	var rooms := 0
	for id: String in SitePreset.ids():
		if only.is_empty() or only.has(id):
			var p := SitePresetProof.plan_for(id)
			var def := DbBossBook.pick(p)
			_room("%s/%s" % [id, String(def.get("id", "?"))], p, MAN)
			rooms += 1
	for body: String in BODIES:
		for kind: String in BODIES[body].kinds:
			if not only.is_empty() and not only.has(kind):
				continue
			var got := 0
			for s in range(1, 30):
				if got >= n:
					break
				var tier := 1 + s % 3
				var rec := SiteDungeonRecord.from_dict({site_id = "probe_%s_%d" % [kind, s], seed = 4000 + s * 131, kind = kind, tier = tier})
				var p := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
				if DbBossBook.boss_pack(p).is_empty():
					continue
				got += 1
				_room("%s/%s/s%d/%s" % [body, kind, s, String(p.get("size", ""))], p, BODIES[body])
				rooms += 1
	print("PROBE done rooms=%d" % rooms)
	quit(0 if rooms > 0 else 1)


func _solid(x: int, y: int, z: int) -> bool:
	if x < 0 or y < 0 or z < 0 or x >= sz.x or y >= sz.y or z >= sz.z:
		return true
	if vol.get_voxel(x, y, z) == 0:
		return false
	for b: Array in open:
		var l: Vector3i = b[0]
		var h: Vector3i = b[1]
		if x >= l.x and x < h.x and y >= l.y and y < h.y and z >= l.z and z < h.z:
			return false
	return true


func _stand(x: int, cy: int, z: int, tol := 6) -> int:
	var best := -1
	var bd := tol
	for y: int in (cols.get(Vector2i(x, z), PackedInt32Array()) as PackedInt32Array):
		if absi(y - cy) < bd:
			bd = absi(y - cy)
			best = y
	return best


## Where the rules let a body stand (DungeonBestiary._move_clamped).
func _rule(c: Vector3i) -> bool:
	return _stand(c.x + 3, c.y, c.z) >= 0 and _stand(c.x - 3, c.y, c.z) >= 0 and _stand(c.x, c.y, c.z + 3) >= 0 and _stand(c.x, c.y, c.z - 3) >= 0


func _fits(c: Vector3i, body: Dictionary) -> bool:
	var r := int(float(body.r) * 16.0)
	var h := int(float(body.h) * 16.0)
	var st := maxi(3, r / 5)
	for y in range(10, h, maxi(5, h / 9)):
		for dx in range(-r, r + 1, st):
			for dz in range(-r, r + 1, st):
				if dx * dx + dz * dz <= r * r and _solid(c.x + dx, c.y + y, c.z + dz):
					return false
	return true


func _wall(a: Vector3i, b: Vector3i) -> bool:
	var d := Vector3(b - a)
	var n := maxi(1, int(ceilf(Vector2(d.x, d.z).length())))
	for i in range(1, n):
		var p := Vector3(a) + d * (float(i) / n)
		if _solid(roundi(p.x), roundi(p.y) + 17, roundi(p.z)) and _solid(roundi(p.x), roundi(p.y) + 23, roundi(p.z)):
			return true
	return false


## An arrow from his eyes to the middle of the body.
func _shot(a: Vector3i, b: Vector3i, body: Dictionary) -> bool:
	var from := Vector3(a) + Vector3(0.5, 23.0, 0.5)
	var to := Vector3(b) + Vector3(0.5, float(body.h) * 9.0, 0.5)
	var n := int(from.distance_to(to))
	for i in range(3, n - int(float(body.r) * 16.0)):
		var p := from.lerp(to, float(i) / n)
		if _solid(floori(p.x), floori(p.y), floori(p.z)):
			return false
	return true


func _room(label: String, p: Dictionary, body: Dictionary) -> void:
	var lv := int(DbBossBook.boss_pack(p).get("level", 0))
	var built := SiteDungeonBuilder.build_level(p, lv)
	vol = built.volume
	sz = vol.get_size()
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	open = []
	for bk: Dictionary in built.blockers:
		open.append([(bk.lo as Vector3i) - o, (bk.hi as Vector3i) - o])
	var walk := SiteDungeonWalk.lint(built, p, lv, {keep_reach = true})
	var reach: Dictionary = walk.get("reach", {})
	var mp: Dictionary = (built.mission_points as Dictionary).get("boss", {})
	if mp.is_empty() or reach.is_empty():
		print("ROOM %s: no boss place (level %d)" % [label, lv])
		return
	var room := String(mp.room)
	var rm: Dictionary = (built.rooms as Dictionary)[room]
	var lo: Vector3i = (rm.lo as Vector3i) - o
	var hi: Vector3i = (rm.hi as Vector3i) - o
	cols = {}
	for c: Vector3i in reach:
		var k := Vector2i(c.x, c.z)
		var a: PackedInt32Array = cols.get(k, PackedInt32Array())
		a.append(c.y)
		cols[k] = a
	# the graph of the places looked at
	var pts: Dictionary = {}
	for c: Vector3i in reach:
		if posmod(c.x, G) == 0 and posmod(c.z, G) == 0:
			pts[c] = 0
	var dais: Vector3i = (mp.pos as Vector3i) - o
	var start := Vector3i(-1, -1, -1)
	var sd := INF
	for c: Vector3i in pts:
		var d := Vector3(c - dais).length()
		if d < sd and _rule(c):
			sd = d
			start = c
	if start.x < 0:
		print("ROOM %s: nowhere for him to stand" % label)
		return
	var far := _flood(start, pts, func(c: Vector3i) -> bool: return _rule(c))
	var inside := func(c: Vector3i) -> bool: return c.x >= lo.x and c.x < hi.x and c.z >= lo.z and c.z < hi.z and c.y >= lo.y - 8 and c.y < hi.y
	# body
	var fit := {}
	var n_in := 0
	var f_in := 0
	var n_out := 0
	var f_out := 0
	for c: Vector3i in far:
		var isin: bool = inside.call(c)
		if not isin and int(far[c]) * G * S > FOLLOW_M:
			continue
		var ok := _fits(c, body)
		if ok:
			fit[c] = 0
		if isin:
			n_in += 1
			f_in += int(ok)
		else:
			n_out += 1
			f_out += int(ok)
	var home := {}
	if fit.has(start):
		home = _flood(start, fit, func(_c: Vector3i) -> bool: return true)
	else:
		var bd := INF
		var c1 := start
		for c: Vector3i in fit:
			if inside.call(c) and Vector3(c - start).length() < bd:
				bd = Vector3(c - start).length()
				c1 = c
		if fit.has(c1):
			home = _flood(c1, fit, func(_c: Vector3i) -> bool: return true)
	var h_in := 0
	var out_m := 0.0
	var heights := {}
	for c: Vector3i in home:
		if inside.call(c):
			h_in += 1
			heights[c.y - start.y] = int(heights.get(c.y - start.y, 0)) + 1
		else:
			out_m = maxf(out_m, int(far.get(c, 0)) * G * S)
	print("ROOM %s level %d %s %.0fx%.0f m, %.1f high; bodyspots in room %d, has room at %d%%, at his place %s, connected %d%%; follows out to %.1f m with room (rules let him %d places there, room at %d%%)" % [
		label, lv, room, (hi.x - lo.x) * S, (hi.z - lo.z) * S, (hi.y - lo.y) * S, n_in, 100 * f_in / maxi(1, n_in), fit.has(start), 100 * h_in / maxi(1, n_in), out_m, n_out, 100 * f_out / maxi(1, n_out)])
	# the hero
	var girth := maxf(float(body.r), float(body.front))
	var gap := (HERO_R + girth + STAND_OFF) / S
	var ai := REACH_M / S
	var held := (HERO_R + girth + STAND_OFF + 0.8) / S
	var offs: Array[Vector2i] = []
	var rr := int(ceilf((gap + ai) / G))
	for dx in range(-rr, rr + 1):
		for dz in range(-rr, rr + 1):
			var f := Vector2(dx, dz).length() * G
			if f <= gap + ai:
				offs.append(Vector2i(dx * G, dz * G))
	offs.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return absf(a.length() - gap) < absf(b.length() - gap))
	var hero: Dictionary = {}
	for c: Vector3i in pts:
		if inside.call(c) or int(far.get(c, 9999)) * G * S <= 6.0:
			hero[c] = false
	for _k in 2:                       # up a jump, and up another from there
		for c: Vector3i in hero.keys():
			for dx in [-8, -4, 0, 4, 8]:
				for dz in [-8, -4, 0, 4, 8]:
					for y in range(c.y + jump, c.y + 4, -1):
						var q := Vector3i(c.x + dx, y, c.z + dz)
						if _solid(q.x, y - 1, q.z) and not _solid(q.x, y, q.z):
							if not pts.has(q) and not hero.has(q) and _clear(q):
								hero[q] = true
							break
	var ups := 0
	var top := 0
	for c: Vector3i in hero:
		ups += int(bool(hero[c]))
		top = maxi(top, c.y - start.y)
	if plant == "ledge":               # planted fault: a place 3.5 m over his floor that nobody climbs to
		hero[start + Vector3i(12, 56, 0)] = true
	for turn in 2:
		var where: Dictionary = far if turn == 0 else home
		var name_w := "he goes by today's rules" if turn == 0 else "he went only where he has room"
		var safe := 0
		var sword := 0
		var bow := 0
		var jumped := 0
		var hs: Dictionary = {}
		var ex := ""
		for q: Vector3i in hero:
			var can := false
			var close := {}
			var near := Vector3i.ZERO
			var nd := INF
			for of: Vector2i in offs:
				for dy in [0]:
					var y := _stand(q.x + of.x, q.y, q.z + of.y, 60)
					if y < 0:
						continue
					var b := Vector3i(q.x + of.x, y, q.z + of.y)
					if not where.has(b):
						continue
					var flat := of.length()
					if flat < nd:
						nd = flat
						near = b
					var d3 := Vector2(maxf(0.0, flat - gap), b.y - q.y).length()
					var d0 := Vector2(flat, b.y - q.y).length()
					if (d3 <= ai or d0 <= held) and not _wall(b, q):
						can = true
						break
				if can:
					break
			if can:
				continue
			safe += 1
			jumped += int(bool(hero[q]))
			close = {}
			if nd < INF and nd * S <= SWORD_M + girth and absf(near.y - q.y) * S <= 1.8 and not _wall(near, q):
				sword += 1
				close = {a = 1}
			if _shot(q, start, body):
				bow += 1
			if not close.is_empty() or _shot(q, start, body):
				var key := "%+.1f m%s" % [(q.y - start.y) * S, " (jump)" if bool(hero[q]) else ""]
				hs[key] = int(hs.get(key, 0)) + 1
				if ex == "":
					ex = str(q + o)
		print("  up: %d places by a jump, the highest place of a hero %.1f m over his floor" % [ups, top * S])
		print("  safe where %s: of %d places of a hero %d out of his reach (%d by a jump); with a sword on him %d, with a bow %d; heights over his floor %s, one at %s" % [name_w, hero.size(), safe, jumped, sword, bow, str(hs), ex])
	# shot at from the other rooms of the level
	var from: Dictionary = {}
	for rid: Variant in built.rooms:
		if String(rid) == room:
			continue
		var r2: Dictionary = (built.rooms as Dictionary)[rid]
		var l2: Vector3i = (r2.lo as Vector3i) - o
		var h2: Vector3i = (r2.hi as Vector3i) - o
		var seen := 0
		var best := INF
		for c: Vector3i in pts:
			if posmod(c.x, 8) != 0 or posmod(c.z, 8) != 0 or c.x < l2.x or c.x >= h2.x or c.z < l2.z or c.z >= h2.z or c.y < l2.y - 8 or c.y >= h2.y or inside.call(c):
				continue
			if Vector3(c - start).length() * S < 40.0 and _shot(c, start, body):
				seen += 1
				best = minf(best, Vector3(c - start).length() * S)
		if seen > 0:
			from[String(rid)] = "%d places from %.0f m" % [seen, best]
	print("  seen from other rooms: %s" % str(from))
	_doors(built, o, lo, hi, far, body)
	_way("the entrance", built.entrance_pos as Vector3i, o, start, far, inside, body)
	for rid: Variant in ((p.levels[lv] as Dictionary).get("entries", []) as Array):
		var er: Dictionary = (built.rooms as Dictionary).get(rid, {})
		if not er.is_empty():
			_way("the stair room %s" % str(rid), er.centre as Vector3i, o, start, far, inside, body)


func _clear(q: Vector3i) -> bool:
	for y in range(0, 26, 5):
		for d: Vector2i in [Vector2i.ZERO, Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
			if _solid(q.x + d.x, q.y + y, q.z + d.y):
				return false
	return true


## Steps from `start` over `pts` (Vector3i, G apart), where `may` holds.
func _flood(start: Vector3i, pts: Dictionary, may: Callable) -> Dictionary:
	var by: Dictionary = {}
	for c: Vector3i in pts:
		var k := Vector2i(c.x, c.z)
		if not by.has(k):
			by[k] = []
		(by[k] as Array).append(c)
	var out := {start: 0}
	var q: Array[Vector3i] = [start]
	var i := 0
	while i < q.size():
		var c := q[i]
		i += 1
		for d: Vector2i in [Vector2i(G, 0), Vector2i(-G, 0), Vector2i(0, G), Vector2i(0, -G)]:
			for b: Vector3i in by.get(Vector2i(c.x + d.x, c.z + d.y), []):
				if absi(b.y - c.y) <= 5 and not out.has(b) and may.call(b):
					out[b] = int(out[c]) + 1
					q.append(b)
	return out


## Each doorway of his room (a place just inside whose neighbour is out): is there a place in it, abreast of where one
## walks through, at which he has room; where not, what stops him: the least width at his shoulders and the least height.
func _doors(built: Dictionary, o: Vector3i, lo: Vector3i, hi: Vector3i, far: Dictionary, body: Dictionary) -> void:
	for d: Dictionary in built.doors:
		var b: Vector3i = (d.base as Vector3i) - o
		if b.x < lo.x - 24 or b.x > hi.x + 24 or b.z < lo.z - 24 or b.z > hi.z + 24 or b.y < lo.y - 24 or b.y > hi.y:
			continue
		var n: Vector3i = d.n
		var side := Vector3i(absi(n.z), 0, absi(n.x))
		var worst := 1.0
		var r := int(float(body.r) * 16.0)
		var h_at := [999, 999]                # headroom in the middle, and at his shoulders
		for k in range(0, int(d.depth) + 1, 2):
			var ok := 0
			var tried := 0
			for s in range(-int(d.w) / 2, int(d.w) / 2 + 1, 2):
				var c := b + side * s - n * k
				var y := _stand(c.x, b.y, c.z, 12)
				if y < 0:
					continue
				tried += 1
				ok += int(_fits(Vector3i(c.x, y, c.z), body))
			if tried > 0:
				worst = minf(worst, float(ok) / tried)
			var m := b - n * k
			for i in 2:
				for e in ([0] if i == 0 else [-r, r]):
					var hh := 4
					while hh < 160 and not _solid(m.x + side.x * int(e), m.y + hh, m.z + side.z * int(e)):
						hh += 1
					h_at[i] = mini(int(h_at[i]), hh)
		print("  door %s %d wide %d high %d deep: room for him abreast %d%% of it at the worst; headroom middle %.1f m, at his shoulders %.1f m" % [
			str(d.id), int(d.w), int(d.h), int(d.depth), int(worst * 100.0), int(h_at[0]) * S, int(h_at[1]) * S])


## The last way in, from `whence`: along the steps of `far` back to him.
func _way(whence: String, ent0: Vector3i, o: Vector3i, start: Vector3i, far: Dictionary, inside: Callable, body: Dictionary) -> void:
	var ent := ent0 - o
	var at := start
	var bd := INF
	for c: Vector3i in far:
		var d := Vector3(c - ent).length()
		if d < bd:
			bd = d
			at = c
	var prof: Array[String] = []
	var seen := -1.0
	var into := -1.0
	var last_y := at.y
	var low := 999
	var thin := 999
	var turns := 0
	var last_d := Vector2i.ZERO
	var y16 := -9999
	while int(far[at]) > 0:
		var left := int(far[at]) * G * S
		if seen < 0.0 and _shot(at, start, body):
			seen = left
		if into < 0.0 and inside.call(at):
			into = left
		for d: Vector2i in [Vector2i(G, 0), Vector2i(-G, 0), Vector2i(0, G), Vector2i(0, -G)]:
			var moved := false
			for y in range(-5, 6):
				var b := Vector3i(at.x + d.x, at.y + y, at.z + d.y)
				if far.has(b) and int(far[b]) == int(far[at]) - 1:
					at = b
					moved = true
					break
			if moved:
				break
		if into < 0.0 and left <= 30.0:
			if y16 == -9999:
				y16 = at.y
			var w := _width(at)
			var h := 0
			while h < 160 and not _solid(at.x, at.y + h, at.z):
				h += 1
			low = mini(low, h)
			thin = mini(thin, w)
			if int(left * 4.0) % 8 == 0:
				prof.append("%.0f:%+.1f/%.1f/%.1f" % [left, (at.y - start.y) * S, w * S, h * S])
	print("  way from %s: comes into the room %.1f m before him, first seen at %.1f m; the last way out there narrowest %.1f m, lowest %.1f m, falls %.1f m to his floor; [m before him: height over his floor/width/headroom] %s" % [whence,
		into, seen, thin * S, low * S, (y16 - start.y) * S if y16 != -9999 else 0.0, ", ".join(prof)])


func _width(c: Vector3i) -> int:
	var best := 999
	for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
		var n := 1
		for s in [1, -1]:
			for i in range(1, 80):
				if _solid(c.x + d.x * i * s, c.y + 14, c.z + d.y * i * s):
					break
				n += 1
		best = mini(best, n)
	return best

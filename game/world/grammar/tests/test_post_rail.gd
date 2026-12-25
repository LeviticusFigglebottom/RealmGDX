extends SceneTree
## Post and rail (PostRail), wherever it is put up.
##   L  a line at every slant and slope: every rail meets two posts, no two posts nearer than half the bay, rails end where the posts are
##   B  Belorgard's trails: the same on its own ground, by its own runs; the line lies within the old cells' reach; no gap but where the
##      way, the water, a step or another boundary is
##   Y  the settlements' yards and paddocks: the same; a fence begins and ends where its cells do, so no gate is wider or narrower
##   P  a pen: closed but for its gate, one post at each corner
##   F  (fault) the stair of half-metre cells it was laid as: how many of its pieces are posts, along the way and aslant
## godot --headless --path game --script res://world/grammar/tests/test_post_rail.gd

const PostRail := preload("res://world/grammar/post_rail.gd")
const SEED := 1

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
	print("%s %s %s" % ["PASS" if cond else "FAIL", id, what])


## What is wrong with a stretch: rails without a post at both ends, posts too near, bays too long, bays left out, a rail in or far over
## the ground between its posts (all but the cliffs' counted where nothing should be).
func _judge(laid: Dictionary, ground: Callable, sum: Dictionary) -> void:
	var posts: PackedVector3Array = laid["posts"]
	var bays: Array[Vector2i] = laid["bays"]
	sum["posts"] = int(sum.get("posts", 0)) + posts.size()
	sum["bays"] = int(sum.get("bays", 0)) + bays.size()
	var joined := {}
	for b in bays:
		if b.x < 0 or b.y >= posts.size() or b.x == b.y:
			sum["loose"] = int(sum.get("loose", 0)) + 1
			continue
		joined[b.x] = true
		joined[b.y] = true
		var l := Vector2(posts[b.y].x - posts[b.x].x, posts[b.y].z - posts[b.x].z).length()
		sum["m"] = float(sum.get("m", 0.0)) + l
		sum["long"] = int(sum.get("long", 0)) + (1 if l > PostRail.BAY_MOST_M + 0.01 else 0)
		for q in [0.25, 0.5, 0.75]:
			var p := posts[b.x].lerp(posts[b.y], q)
			var over := p.y - float(ground.call(p.x, p.z))
			sum["buried"] = int(sum.get("buried", 0)) + (1 if over < -0.7 else 0)          # the upper rail lies 0.8 m over the line
			sum["high"] = int(sum.get("high", 0)) + (1 if over > 0.75 else 0)
	for q in posts.size():
		sum["alone"] = int(sum.get("alone", 0)) + (0 if joined.has(q) else 1)
		for q2 in range(q + 1, posts.size()):
			var a := Vector2(posts[q].x, posts[q].z).distance_to(Vector2(posts[q2].x, posts[q2].z))
			sum["near"] = int(sum.get("near", 0)) + (1 if a < PostRail.BAY_M * 0.5 - 0.01 else 0)
	sum["gaps"] = int(sum.get("gaps", 0)) + maxi(0, posts.size() - 1 - bays.size())


func _good(s: Dictionary) -> bool:
	return int(s["bays"]) > 0 and int(s.get("loose", 0)) + int(s.get("near", 0)) + int(s.get("long", 0)) == 0


func _told(s: Dictionary) -> String:
	return "%d posts, %d bays, %.0f m: %d rails without two posts, %d pairs of posts nearer than half a bay, %d bays too long, %d left out on a steep step, %d posts alone, %d places buried, %d hanging high" % [
		s.get("posts", 0), s.get("bays", 0), s.get("m", 0.0), s.get("loose", 0), s.get("near", 0), s.get("long", 0), s.get("gaps", 0), s.get("alone", 0), s.get("buried", 0), s.get("high", 0)]


## The cells of a line as the runs' stair has them.
static func _stair(pts: PackedVector2Array) -> Array[Vector2i]:
	var chain: Array[Vector2i] = []
	var prev := Vector2i(1 << 20, 0)
	for p in pts:
		var c := Vector2i(int(floor(p.x * 2.0)), int(floor(p.y * 2.0)))
		if prev.x == (1 << 20):
			chain.append(c)
			prev = c
			continue
		while prev != c:
			if prev.x != c.x:
				prev.x += signi(c.x - prev.x)
			else:
				prev.y += signi(c.y - prev.y)
			chain.append(prev)
	return chain


## [pieces, posts among them] as the old picker chose: a post at every fourth cell and at every turn.
static func _old(chain: Array[Vector2i]) -> Vector2i:
	var posts := 0
	for k in chain.size():
		var turn := k > 0 and k + 1 < chain.size() and (chain[k - 1].x != chain[k].x) != (chain[k + 1].x != chain[k].x)
		posts += 1 if k % 4 == 0 or turn else 0
	return Vector2i(chain.size(), posts)


func _run() -> void:
	# L
	var s := {}
	var told: Array[String] = []
	for deg in range(0, 91, 9):
		for slope: float in [0.0, 0.2, 0.5, 0.9]:
			var dir := Vector2.from_angle(deg_to_rad(deg))
			var pts := PackedVector2Array()
			for k in 25:
				pts.append(Vector2(3.1, 7.7) + dir * float(k) + dir.orthogonal() * sin(k * 0.3) * 0.4)
			var ground := func(x: float, z: float) -> float: return floorf(slope * (Vector2(x, z) - pts[0]).dot(dir) * 4.0) * 0.25
			_judge(PostRail.lay(PostRail.line_of(pts), ground), ground, s)
		if deg % 45 == 0:
			var way := PackedVector2Array()
			for k in 25:
				way.append(Vector2.from_angle(deg_to_rad(deg)) * float(k))
			var o := _old(_stair(way))
			told.append("at %d degrees %d of %d pieces" % [deg, o.y, o.x])
	_ok("L", _good(s) and int(s.get("gaps", 0)) + int(s.get("alone", 0)) + int(s.get("buried", 0)) + int(s.get("high", 0)) == 0, _told(s))
	# B
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(SEED, &"temperate_meadow", true)
	var f := bel.voxel_field
	s = {}
	var seen := {}
	var runs := 0
	var old := Vector2i.ZERO
	var off := 0.0
	var on := func(x: float, z: float) -> float: return f.height_range(x, z, 0.25, 0.25).x
	for run: Dictionary in bel.site_plan.get(&"runs"):
		if String(run["type"]) != "fence":
			continue
		runs += 1
		old += _old(_stair(run["pts"]))
		var pts: PackedVector2Array = run["pts"]
		for laid: Dictionary in VoxelOverworld.fences_of(pts, f, seen):
			_judge(laid, on, s)
			for sp in PostRail.spots(laid):
				var near := INF
				for k in pts.size() - 1:
					near = minf(near, Geometry2D.get_closest_point_to_segment(Vector2(sp.x, sp.z), pts[k], pts[k + 1]).distance_to(Vector2(sp.x, sp.z)))
				off = maxf(off, near)
	_ok("B", runs > 4 and _good(s) and off < 0.5, "%d runs by the trails: %s; at most %.2f m beside the run" % [runs, _told(s), off])
	_ok("B", int(s.get("alone", 0)) * 50 <= int(s["posts"]) and int(s.get("buried", 0)) + int(s.get("high", 0)) <= int(s["bays"]) / 50, "hardly a post alone, hardly a rail in the ground or a sheep's height over it")
	_ok("F", old.y * 2 > old.x, "(fault) as a stair %d of the %d pieces by the trails were posts; %s" % [old.y, old.x, ", ".join(told)])
	# Y
	s = {}
	var ends := 0
	var chains := 0
	var d := RegionDesign.new()
	d.setup(bel, SEED, RegionDesign.make_plan(SEED, [], 0, {}), true)
	for st: Dictionary in d.sites:
		if not st.has("dress"):
			continue
		for ch: Dictionary in st["dress"]["chains"]:
			if String(ch["kind"]) != "fence":
				continue
			var cells: PackedVector2Array = ch["cells"]
			var ys: PackedFloat32Array = ch["ys"]
			var foot := func(x: float, z: float) -> float:
				var at := 0
				for q in cells.size():
					if cells[q].distance_squared_to(Vector2(x, z)) < cells[at].distance_squared_to(Vector2(x, z)):
						at = q
				return ys[at]
			var laid := PostRail.lay(PostRail.line_of(cells), foot)
			chains += 1
			if (laid["posts"] as PackedVector3Array).is_empty():
				ends += 1 if cells.size() > 3 else 0
				continue
			_judge(laid, foot, s)
			var posts: PackedVector3Array = laid["posts"]
			var z := posts[posts.size() - 1]
			if Vector2(posts[0].x, posts[0].z).distance_to(cells[0]) > 0.01 or (Vector2(z.x, z.z).distance_to(cells[cells.size() - 1]) > 0.01 and cells[0] != cells[cells.size() - 1]):
				ends += 1
	_ok("Y", chains >= 10 and _good(s) and ends == 0, "%d yards and paddocks: %s; %d of them begin or end elsewhere than their cells" % [chains, _told(s), ends])
	# P
	var rim := {"n": [], "e": [], "s": [], "w": []}
	for k in range(-10, 11):
		var u := float(k) * 0.5
		(rim["n"] as Array).append(Vector2(u, -4.0))
		if absf(u) > 1.0:
			(rim["s"] as Array).append(Vector2(u, 4.0))
	for k in range(-7, 8):
		(rim["e"] as Array).append(Vector2(5.0, float(k) * 0.5))
		(rim["w"] as Array).append(Vector2(-5.0, float(k) * 0.5))
	var flat := func(_x: float, _z: float) -> float: return 0.0
	var gated := StockPens._runs(rim)
	s = {}
	for r in gated:
		_judge(PostRail.lay(PostRail.line_of(r), flat), flat, s)
	_ok("P", gated.size() == 1 and _good(s) and int(s.get("gaps", 0)) == 0 and is_equal_approx(gated[0][0].distance_to(gated[0][gated[0].size() - 1]), 3.0), "a pen with a gate of 2.5 m: %d run, %s" % [gated.size(), _told(s)])
	for k in range(-2, 3):
		(rim["s"] as Array).insert(8 + k + 2, Vector2(float(k) * 0.5, 4.0))
	var whole := StockPens._runs(rim)
	s = {}
	var laid2 := PostRail.lay(PostRail.line_of(whole[0]), flat)
	_judge(laid2, flat, s)
	var faces := PackedVector3Array()
	PostRail.solid(laid2, faces)
	_ok("P", whole.size() == 1 and _good(s) and int(s["bays"]) == int(s["posts"]) and faces.size() == int(s["bays"]) * 30 and absf(float(s["m"]) - 36.0) < 0.1, "one without: closed all round, %s" % _told(s))
	print("SUMMARY test_post_rail: %d checks, %d failed" % [checks, fails])
	quit(0 if fails == 0 else 1)

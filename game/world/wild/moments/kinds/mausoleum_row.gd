extends PlaceMoment
## The mausoleum row: somebody is at home. By night a light burns behind one of the gates; whoever comes near it sees it go out, hears
## slippers, and it burns behind another. Running after it brings nothing. But a gate that has a chain on it is no way in any more: he hangs
## the sexton's chains, one gate after the other, until the light has nowhere left to go, and then he knocks.
## Kept: `chains` (he has taken them), `shut` (a bit for each gate that is chained), `home` (which gate it was, from 1, at the end).

var gates: Array = []                     # [{pos: the sill, out: the way to the lane}], from the head of the street on
var here := -1                            # behind which the light burns, -1 none
var _next := -1
var _dark := 0.0                          # so long it is out, on its way
var _chase := 0                           # how often it has fled since he last hung a chain
var _floor := INF


func ready() -> void:
	if gates.is_empty() or _floor != floor_y:          # (its ground has come)
		_floor = floor_y
		_find()
	here = -1
	_next = -1
	_dark = 0.0
	_chase = 0
	if ended() != 0:
		var g := num("home") - 1
		if g < 0 or g >= gates.size():
			g = _best(me()) if not gates.is_empty() else -1
		if g >= 0:
			thing("mat", before(g, 0.75), _turn(g), Vector2(0.7, 0.6), 0.5, _draw_mat)
			_light(g, 1.0)
		return
	if num("chains") == 0:
		thing("heap", heap(), yaw, Vector2(0.8, 0.6), 0.6, _draw_heap)
	for i in gates.size():
		_chain(i)


## The gates of the houses that stand, as many as he has chains for.
func _find() -> void:
	gates.clear()
	for h: Dictionary in pm.pl.bodies.hooks_of(id, "gate"):
		gates.append({"pos": h["pos"], "out": Vector3(sin(float(h["yaw"])), 0.0, cos(float(h["yaw"])))})
	gates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return local(a["pos"]).y > local(b["pos"]).y)
	if gates.size() > int(rule("most")):
		gates.resize(int(rule("most")))


static func _draw_heap(c: PoiCanvas) -> void:
	for q in 5:
		c.ring("rust" if q % 2 == 0 else "stone2", c.cx - 3 + q * 2, c.cz + (q * 3) % 4 - 2, 2.6, 1.4, c.gy + q / 2, c.gy + q / 2)
	bar(c, "rust", Vector3(0.3, 0.05, 0.0), Vector3(0.6, 0.05, 0.35), 1)


static func _draw_chain(c: PoiCanvas) -> void:
	for s: float in [-1.0, 1.0]:
		for q in 13:
			if q % 3 != 2:
				var x := s * (-0.65 + 0.108 * float(q))
				box(c, "rust" if q % 2 == 0 else "stone2", Vector3(x, 0.55 + 0.1 * float(q), 0.0), Vector3(x + 0.1, 0.65 + 0.1 * float(q), 0.08))
	box(c, "rust", Vector3(-0.12, 1.05, 0.08), Vector3(0.12, 1.3, 0.2))


static func _draw_mat(c: PoiCanvas) -> void:
	box(c, "straw", Vector3(-0.5, 0.0, -0.3), Vector3(0.5, 0.05, 0.3))
	box(c, "cloth", Vector3(-0.38, 0.06, -0.06), Vector3(0.38, 0.08, 0.06))
	box(c, "hide", Vector3(0.12, 0.06, -0.24), Vector3(0.22, 0.18, -0.02))
	box(c, "hide", Vector3(0.28, 0.06, -0.22), Vector3(0.38, 0.18, 0.0))


# ------------------------------------------------------------------ the street

func heap() -> Vector3:                   # at the head of the street, off the way in: the place's own spot is not to lie under it
	var h := hook("act:read")
	return at(-3.0 * (signf(local(h["pos"]).x + 0.01) if not h.is_empty() else 1.0), rule("heap_z"))


func before(i: int, m: float) -> Vector3:      # so far before a gate, on the steps or the flags
	var g: Dictionary = gates[i]
	return foot((g["pos"] as Vector3) + (g["out"] as Vector3) * m)


func _turn(i: int) -> float:
	var o: Vector3 = gates[i]["out"]
	return atan2(o.x, o.z)


func is_shut(i: int) -> bool:
	return num("shut") & (1 << i) != 0


func open_ones() -> Array[int]:
	var out: Array[int] = []
	for i in gates.size():
		if not is_shut(i):
			out.append(i)
	return out


func _chain(i: int) -> void:
	if is_shut(i):
		thing("chain%d" % i, (gates[i]["pos"] as Vector3) + (gates[i]["out"] as Vector3) * 0.12, _turn(i), Vector2(0.9, 0.4), 2.2, _draw_chain)
	else:
		gone("chain%d" % i)


## The light behind a gate, and a flame small enough to be a lamp on a table.
func _light(i: int, k: float) -> void:
	var p: Vector3 = (gates[i]["pos"] as Vector3) - (gates[i]["out"] as Vector3) * 0.35
	lamp("light", p + Vector3(0.0, 1.3, 0.0) + (gates[i]["out"] as Vector3) * 0.5, "lamp", 2.2 * k, 7.0)
	thing("glow", p + Vector3(0.0, 0.9, 0.0) + (gates[i]["out"] as Vector3) * 0.12, _turn(i), Vector2(0.4, 0.3), 0.7, func(c: PoiCanvas) -> void:
		box(c, "lamp", Vector3(-0.12, 0.0, -0.06), Vector3(0.12, 0.3, 0.06))
		box(c, "rust", Vector3(-0.16, 0.3, -0.08), Vector3(0.16, 0.36, 0.08)))


## The open gate that lies farthest from him.
func _best(from: Vector3, but := -1) -> int:
	var out := -1
	for i in open_ones():
		if i != but and (out < 0 or flat(gates[i]["pos"], from) > flat(gates[out]["pos"], from)):
			out = i
	return out


func cornered() -> bool:
	return num("chains") != 0 and open_ones().size() == 1 and here == open_ones()[0]


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0 or gates.size() < 2:
		return []
	if num("chains") == 0:
		return [{"key": "chains", "at": heap(), "reach": 1.5, "text": word("chains")}]
	var out: Array = []
	for i in gates.size():
		if flat(before(i, 0.9), me()) > 3.0:                      # (asked of the ground only where he is)
			continue
		if cornered() and i == here:
			out.append({"key": "knock", "at": before(i, 0.9), "text": word("knock")})
		elif not is_shut(i) and i != here:
			out.append({"key": "hang%d" % i, "at": before(i, 0.9), "text": word("hang")})
	return out


func use(key: String) -> void:
	if key.begins_with("hang"):
		if not in_hours():
			say("by_day")
			return
		var i := int(key.trim_prefix("hang"))
		put("shut", num("shut") | (1 << i))
		_chase = 0
		_chain(i)
		cue("chain", gates[i]["pos"], 2.0)
		if _next == i:                                        # it was on its way in there
			_next = _best(me())
		if open_ones().size() == 1:
			say("last")
		elif open_ones().size() == gates.size() - 1:
			say("first")
		return
	match key:
		"chains":
			if not in_hours():
				say("by_day")
				return
			put("chains", 1)
			gone("heap")
			cue("chain", heap(), 0.0)
			say("taken")
		"knock":
			cue("knock", gates[here]["pos"], 2.0)
			ask(word("home_title"), word("home_text"), [{"id": "stay", "text": word("stay")}, {"id": "go", "text": word("go")}])


func chose(id_c: String) -> void:
	if id_c in ["stay", "go"] and here >= 0:
		put("home", here + 1)
		end(id_c)


# ------------------------------------------------------------------ whoever it is

func near(dt: float, p: Vector3) -> void:
	if ended() != 0 or gates.size() < 2 or pm._asking == self:
		return
	dt = minf(dt, 0.1)
	if not in_hours():
		if here >= 0:
			here = -1
			gone("light")
			gone("glow")
		return
	if here < 0:
		_dark -= dt
		if _dark <= 0.0:
			if _next < 0 or is_shut(_next):
				_next = _best(p)
			here = _next
			_next = -1
			if here >= 0:
				_light(here, 1.0)
				if num("chains") != 0:
					cue("lit", gates[here]["pos"], -6.0)
		return
	_light(here, 0.9 + 0.1 * sin(time * 7.0))
	if is_shut(here) or cornered() or flat(p, gates[here]["pos"]) > rule("shy_m"):
		return
	_flee(p)


## Out it goes; and slippers, and it is lit again elsewhere. Whoever only runs after it loses what they have.
func _flee(p: Vector3) -> void:
	var was := here
	here = -1
	_dark = rule("dark_s")
	_next = _best(p, was)
	gone("light")
	gone("glow")
	cue("out", gates[was]["pos"], 0.0)
	cue("slippers", (gates[was]["pos"] as Vector3).lerp(gates[_next]["pos"], 0.4) if _next >= 0 else gates[was]["pos"], 0.0)
	if num("chains") == 0:
		if _chase == 0:
			say("goes_out")
		_chase = 1
		return
	_chase += 1
	if _chase >= 3 and num("shut") != 0:
		_chase = 0
		var i := 0
		while not is_shut(i):
			i += 1
		put("shut", num("shut") & ~(1 << i))
		_chain(i)
		cue("chain", gates[i]["pos"], 2.0, 0.8)
		say("falls")
	elif _chase == 1 and num("shut") == 0:
		say("goes_out")

extends PlaceMoment
## The crypt: the will. Beside the mouth stand stone niches with the heirs in them, pale and sitting, and a table with what there is to share.
## He takes from the table into his hand, as much as he likes, and lays it down before whom he likes, and may take it up again. What he is to
## find is what makes it come out: seventeen spoons in halves, thirds and ninths want an eighteenth, and that one is his; two heaps of a house
## are to be worth the same to her who divides; "among my children" is four, and not the three who sit there.
## Kept: `met`, `s0`..`s3` (what lies before each: how many, or in the sisters' tale which pieces, a bit for each), `hand` (the same, in his
## hand), `own` (his spoon lies with the others), `tries` (it was counted and did not come out), `won` (it has come out and wants an answer).

const Room := preload("res://world/wild/moments/moment_room.gd")
const TABLE := Vector2(-3.05, 1.5)
const TOP_M := 0.86                       # the table's top, and the slabs' before the niches
const SLAB_M := 0.46
const SLAB_Z := 0.86
const STAND_Z := 1.75                     # he stands so far before a niche's middle

var mid_ := Vector3.INF
var face := 0.0
var _floor := INF
var _seats: Array[Transform3D] = []       # the niches, on the ground
var _board := Transform3D.IDENTITY        # the table


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = Room.beside(self, 3.9)
		face = StandIns.yaw_to(mid_, spot())          # its open side is toward whoever comes from the mouth
	_seats.clear()
	for i in niches():
		var x := (float(i) - 0.5 * float(niches() - 1)) * (2.1 if niches() != 2 else 2.9)
		_seats.append(Transform3D(Basis(Vector3.UP, face - x * 0.11), pt(x, -2.75 + 0.09 * x * x)))
	_board = Transform3D(Basis(Vector3.UP, face + PI * 0.5), pt(TABLE.x, TABLE.y))
	_lay()


func pt(x: float, z: float) -> Vector3:
	return foot(mid_ + Vector3(x, 0.0, z).rotated(Vector3.UP, face))


func niches() -> int:
	return int(rule("niches"))


func house() -> bool:                     # the sisters' tale: pieces, each of its own, and not a number of things
	return tale_row().has("worth")


func stand(i: int) -> Vector3:            # where he lays down before one of them
	return foot(_seats[i] * Vector3(0.0, 0.0, STAND_Z))


func by_table() -> Vector3:
	return pt(TABLE.x + 1.0, 1.1)


func table_foot() -> Vector3:
	return pt(TABLE.x + 0.35, 3.35)


# ------------------------------------------------------------------ what is where

func all_() -> int:                       # everything there is to share
	return (1 << (tale_row()["worth"] as Array).size()) - 1 if house() else int(rule("things")) + num("own")


func laid(i: int) -> int:
	return num("s%d" % i)


func on_table() -> int:
	var n := all_() - num("hand")
	for i in niches():
		n -= laid(i)
	return n


## What a heap is worth to the sister who divides.
static func worth_of(mask: int, worth: Array) -> int:
	var n := 0
	for i in worth.size():
		if mask >> i & 1:
			n += int(worth[i])
	return n


## Whether it has come out: 0 not yet, 1 as it should be, 2 only as the three want it, 3 it is all laid out and is wrong.
static func verdict(row: Dictionary, s: Array, own: int, table: int, hand: int) -> int:
	if row.has("worth"):
		if table != 0 or hand != 0:
			return 0
		return 1 if worth_of(int(s[0]), row["worth"]) == worth_of(int(s[1]), row["worth"]) else 3
	if row.has("shares"):
		var n := int(row["things"]) + own
		var right := true
		for i in s.size():
			var part := int((row["shares"] as Array)[i])
			right = right and n % part == 0 and int(s[i]) == n / part
		if right and hand == 0:
			return 1
		return 3 if table == 0 and hand == 0 else 0
	if table != 0 or hand != 0:
		return 0
	var same := s.all(func(v: Variant) -> bool: return int(v) == int(s[0]))
	return 1 if same else (2 if int(s[-1]) == 0 and s.slice(0, -1).all(func(v: Variant) -> bool: return int(v) == int(s[0])) else 3)


func _row() -> Dictionary:
	return tale_row() if tale != 0 else doc


func _judge(asked := false) -> void:
	var s: Array = []
	for i in niches():
		s.append(laid(i))
	match verdict(_row(), s, num("own"), on_table(), num("hand")):
		1:
			put("won", 1)
			cue("right", _seats[0].origin, 2.0)
			_offer()
		2:
			ask(word("three_title"), word("three_text"), [{"id": "other", "text": word("three")}, {"id": "more", "text": word("once_more")}])
		3:
			_vain()
		_:
			if asked:
				_vain()


func _vain() -> void:
	put("tries", mini(num("tries") + 1, 99))
	cue("vain", _board.origin, 0.0)
	var with := {}
	if house():
		var l := worth_of(laid(0), tale_row()["worth"])
		var r := worth_of(laid(1), tale_row()["worth"])
		with = {"better": word("left" if l > r else "right"), "l": _count(l), "r": _count(r)}
	if num("own") != 0:
		say("vain_own")
	else:
		say("vain" if num("tries") == 1 else "vain_more", with)


func _count(n: int) -> String:
	return String((doc["numbers"] as Array)[clampi(n, 0, (doc["numbers"] as Array).size() - 1)])


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("met") == 0:
		return [{"key": "table", "at": by_table(), "text": word("look")}]
	if num("won") != 0:
		return [{"key": "settle", "at": by_table(), "text": word("settle")}]
	var hand := num("hand")
	var out: Array = [{"key": "table", "at": by_table(), "reach": 1.1, "text": word("table")}]
	if _row().has("shares") and num("own") == 0:
		out.append({"key": "own", "at": table_foot(), "reach": 0.95, "text": word("own_known" if num("tries") >= 2 else "own")})
	for i in niches():
		var who := word("who%d" % i)
		if hand != 0:
			out.append({"key": "lay%d" % i, "at": stand(i), "reach": 1.0, "text": word("lay_all", {"who": who}) if house() else word("lay", {"n": _count(hand), "who": who})})
		elif laid(i) != 0:
			out.append({"key": "lift%d" % i, "at": stand(i), "reach": 1.0, "text": word("lift", {"who": who})})
	return out


func use(key: String) -> void:
	match key:
		"table":
			if num("met") == 0:
				put("met", 1)
				show(word("met_title"), word("met_text"))
			else:
				_table_card()
		"settle":
			_offer()
		"own":
			put("own", 1)
			cue("lay", _board.origin, 0.0)
			_place()
			say("own_laid")
		_:
			var i := int(key.right(1))
			if key.begins_with("lay"):
				put("s%d" % i, laid(i) + num("hand"))
				put("hand", 0)
				cue("lay", stand(i), 0.0)
				_place()
				_judge()
			elif key.begins_with("lift"):
				put("hand", laid(i))
				put("s%d" % i, 0)
				cue("take", stand(i), 0.0)
				_place()


func _table_card() -> void:
	var left := on_table()
	var hand := num("hand")
	var rows: Array = []
	var text := ""
	if house():
		for i in (tale_row()["worth"] as Array).size():
			if left >> i & 1:
				rows.append({"id": "p%d" % i, "text": word("p%d" % i)})
		var names := PackedStringArray()
		for i in (tale_row()["worth"] as Array).size():
			if hand >> i & 1:
				names.append(word("n%d" % i))
		text = word("arms_none") if hand == 0 else word("arms", {"list": ", ".join(names)})
	else:
		for n: int in [1, 2, 5]:
			if left >= n:
				rows.append({"id": "n%d" % n, "text": word("take%d" % n)})
		if left > 5:
			rows.append({"id": "all", "text": word("take_all")})
		text = word("lie", {"n": _count(left), "h": _count(hand)})
	if hand != 0:
		rows.append({"id": "back", "text": word("back")})
	if on_table() + hand != all_():
		if hand == 0 and on_table() != 0 and not house():
			rows.append({"id": "count", "text": word("count")})
		rows.append({"id": "clear", "text": word("clear")})
	rows.append({"id": "will", "text": word("will")})
	rows.append({"id": "leave", "text": word("do")})
	ask(word("table_title"), text, rows)


func chose(c: String) -> void:
	if c in ["one", "other"]:
		if num("won") != 0 or c == "other":
			end(c)
		return
	match c:
		"more":
			return
		"will":
			show(word("met_title"), word("met_text"))
			return
		"count":
			_judge(true)
			return
		"back":
			put("hand", 0)
		"clear":
			put("hand", 0)
			for i in niches():
				put("s%d" % i, 0)
		"all":
			put("hand", num("hand") + on_table())
		_:
			var n := int(c.substr(1))
			put("hand", num("hand") + ((1 << n) if house() else n))
	cue("take", _board.origin, 0.0)
	_place()
	if on_table() != 0 and c != "all":
		_table_card()


func _offer() -> void:
	ask(word("won_title"), word("won_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


# ------------------------------------------------------------------ what stands there

func _lay() -> void:
	var how := String(end_row().get("id", ""))
	for i in niches():
		var gone_dark := how == "other" and niches() == 4 and i == 3
		var name_ := 0 if niches() != 4 or i != 3 else (2 if how == "one" else 1)        # 1 scratched out, 2 to be read again
		carved("niche%d" % i, _seats[i].origin, _seats[i].basis.get_euler().y, Vector2(1.05, 1.3), 2.8, func(c: PoiCanvas) -> void:
			_draw_niche(c, name_, not gone_dark), true, name_ + (10 if gone_dark else 0) + i * 100)
		if gone_dark:
			gone("lamp%d" % i)
		else:
			lamp("lamp%d" % i, _seats[i] * Vector3(0.52, 1.5, 0.5), "lamp", 1.1, 3.4)
	carved("table", _board.origin, face + PI * 0.5, Vector2(1.3, 0.7), 1.3, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "table", Vector3.ZERO, Basis.IDENTITY, {"draw": _draw_table, "stops": [[Vector3(0.0, 0.43, 0.0), Vector3(2.2, 0.86, 0.8)]]}), true)
	if ended() == 0:
		var heirs: Array = tale_row().get("heirs", doc["heirs"])
		for i in heirs.size():
			ghost("heir%d" % i, heirs[i], _seats[i] * Vector3(0.0, 0.12, -0.12), _seats[i].basis.get_euler().y, "sit")
			folks.seat("heir%d" % i)
		var at_ := pt(TABLE.x - 0.95, TABLE.y)
		ghost("advocate", doc["advocate"], at_, face + PI * 0.5, "tally")
	lamp("desk", _board * Vector3(0.2, 1.9, 0.5), "crystal" if ended() == 0 else "lamp", 0.9 if ended() == 0 else 1.7, 4.0)
	_goods()
	_place()


## Spoons and bells are all alike, and each piece of the house is its own.
func _goods() -> void:
	var how := String(end_row().get("id", ""))
	if house():
		if how == "other":                # it stands again, in one piece
			carved("whole", _board * Vector3(0.0, TOP_M, 0.0), face + PI * 0.5, Vector2(0.9, 0.5), 1.4, func(c: PoiCanvas) -> void:
				PoiFine.put(c, "whole", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_whole}))
			lamp("parlour", _board * Vector3(0.1, TOP_M + 0.3, 0.55), "lamp", 0.9, 2.2)
			return
		for i in (tale_row()["worth"] as Array).size():
			carved("piece%d" % i, _board.origin, face, Vector2(0.3, 0.3), 0.7, func(c: PoiCanvas) -> void:
				PoiFine.put(c, "piece", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "i": i, "draw": _draw_piece}), false, i)
		return
	var bells := niches() == 4
	if how != "" and not (bells and how == "one"):      # they have taken them along
		if how == "other" and not bells:                # four bowls, and one of them has his spoon
			for q in 4:
				carved("bowl%d" % q, _board * Vector3(-0.75 + 0.5 * float(q), TOP_M, 0.1 * float(q % 2)), face + float(q), Vector2(0.3, 0.3), 0.5, func(c: PoiCanvas) -> void:
					PoiFine.put(c, "bowl", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "spoon": q == 1, "draw": _draw_bowl}), false, q)
		return
	var n := int(rule("things"))
	var rows: Array[Transform3D] = []
	rows.resize(n)
	rows.fill(_board)
	many("goods", rows, Vector2(0.2, 0.25), 0.4, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "good", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_bell if bells else _draw_silver}), int(bells), true)
	if not bells:
		carved("mine", _board.origin, face, Vector2(0.25, 0.25), 0.4, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "mine", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_horn}))


## Everything to where it lies now.
func _place() -> void:
	if house():
		if ended() != 0 and not has_thing("piece0"):
			return
		var worth: Array = tale_row()["worth"]
		var in_heap := [0, 0]
		var s := [laid(0), laid(1)]
		if ended() != 0 and worth_of(int(s[0]), worth) != worth_of(int(s[1]), worth) or ended() != 0 and int(s[0]) == 0:
			s[0] = halves(worth)
			s[1] = all_() - int(s[0])
		for i in worth.size():
			var x := Transform3D(Basis.IDENTITY, Vector3(-0.9 + 0.36 * float(i % 6), TOP_M, -0.19 + 0.38 * float(i / 6)))
			var to := _board * x
			for h in 2:
				if int(s[h]) >> i & 1:
					var k: int = in_heap[h]
					in_heap[h] = k + 1
					to = _seats[h] * Transform3D(Basis.IDENTITY, Vector3(-0.48 + 0.32 * float(k % 4), SLAB_M + 0.33 * float(k / 4), SLAB_Z))
			if ended() == 0 and num("hand") >> i & 1:
				continue                  # (near carries it)
			get_thing("piece%d" % i).global_transform = to
		return
	if not has_thing("goods"):
		return
	var left := on_table()
	var q := 0
	var bells := niches() == 4
	var n := int(rule("things"))
	var mine := _board * _on_board(17)
	for i in niches():
		var here := 3 if ended() != 0 else laid(i)
		for k in here:
			var wide := 6 if bells else 9
			var step_ := 0.2 if bells else 0.125
			var x := Vector3(-0.5 + step_ * float(k % wide), SLAB_M + 0.04 * float(k / wide), SLAB_Z - 0.08 + 0.16 * float(k / wide))
			if q < n:
				put_one("goods", q, _seats[i] * Transform3D(Basis(Vector3.UP, 0.1 * sin(float(k) * 2.3)), x))
			else:                         # the eighteenth is his
				mine = _seats[i] * Transform3D(Basis.IDENTITY, x)
			q += 1
	if ended() == 0:
		var own_there := num("own") != 0 and left > 0      # his lies on the table as long as anything does
		for k in left - int(own_there):
			if q < n:
				put_one("goods", q, _board * _on_board(k))
			q += 1
	if has_thing("mine"):
		get_thing("mine").visible = num("own") != 0
		get_thing("mine").global_transform = mine


static func _on_board(k: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.12 * sin(float(k) * 2.3)), Vector3(-0.92 + 0.22 * float(k % 9), TOP_M, -0.17 + 0.34 * float(k / 9)))


## Which pieces make one of two heaps that are worth the same; 0 when there are none.
static func halves(worth: Array) -> int:
	for mask in range(1, 1 << worth.size()):
		if worth_of(mask, worth) * 2 == worth_of((1 << worth.size()) - 1, worth):
			return mask
	return 0


## What he has in his hand goes with him.
func near(_dt: float, p: Vector3) -> void:
	for i in _seats.size():
		var l := get_thing("lamp%d" % i) as OmniLight3D
		if l != null and ended() == 0:    # they burn steadily when it is settled
			l.light_energy = 1.1 + 0.25 * sin(time * 9.0 + float(i) * 2.0) * sin(time * 2.3 + float(i))
	var hand := num("hand")
	if hand == 0 or ended() != 0:
		return
	var l2 := looks()
	var turned := Basis(Vector3.UP, atan2(l2.x, l2.y))
	var before := Transform3D(turned, p + Vector3(l2.x * 0.45, 0.95, l2.y * 0.45))
	if house():
		var k := 0
		for i in (tale_row()["worth"] as Array).size():
			if hand >> i & 1:
				get_thing("piece%d" % i).global_transform = before * Transform3D(Basis.IDENTITY, Vector3(-0.16 + 0.32 * float(k % 2), 0.3 * float(k / 2), 0.0))
				k += 1
		return
	var n := int(rule("things"))
	var from := n - hand                  # the last ones are in his hand, and the others lie (_place fills them from the first on)
	for k in hand:
		put_one("goods", from + k, before * Transform3D(Basis(Vector3.BACK, (float(k) - 0.5 * float(hand)) * 0.16), Vector3((float(k) - 0.5 * float(hand)) * 0.03, 0.0, 0.0)))


# ------------------------------------------------------------------ how it is made

static func _draw_niche(c: PoiCanvas, name_: int, lit: bool) -> void:
	PoiFine.put(c, "niche", Vector3.ZERO, Basis.IDENTITY, {"name": name_, "draw": _draw_stones, "stops": [[Vector3(0.0, 1.0, -0.3), Vector3(1.6, 2.0, 0.75)], [Vector3(0.0, 0.23, SLAB_Z), Vector3(1.3, 0.46, 0.44)]]})
	if lit:
		c.flame(Vector3(0.66, 1.43, 0.3), 0.11)


static func _draw_stones(f: PoiFine, more: Dictionary) -> void:
	f.box(Vector3(0.0, -0.08, -0.05), Vector3(1.9, 0.4, 1.3), "stone", 0.82, Basis.IDENTITY, 0.96)
	f.box(Vector3(0.0, 1.05, -0.52), Vector3(1.4, 1.9, 0.2), "stone", 0.7)
	for e: float in [-1.0, 1.0]:                       # jambs, each of three stones
		for q in 3:
			f.box(Vector3(e * 0.68, 0.41 + 0.58 * float(q), -0.16), Vector3(0.24 + 0.02 * float(q % 2), 0.565, 0.72), "stone", 0.94 + 0.08 * float((q + int(e > 0.0)) % 2), Basis.IDENTITY, 0.985)
	f.box(Vector3(0.0, 1.97, -0.14), Vector3(1.86, 0.06, 0.9), "stone", 0.75)
	f.box(Vector3(0.0, 2.14, -0.14), Vector3(1.74, 0.3, 0.8), "stone", 1.05)      # the lintel, with the name
	f.box(Vector3(0.0, 2.32, -0.14), Vector3(1.9, 0.07, 0.94), "stone", 0.8)
	var l := Vector3(-0.95, 2.35, 0.0)
	var r := Vector3(0.95, 2.35, 0.0)
	var top := Vector3(0.0, 2.68, 0.0)
	for z: float in [0.3, -0.58]:                      # a gable on it
		var o := Vector3(0.0, 0.0, z)
		f.tri(l + o, r + o, top + o, Vector3(0.0, 2.45, -0.14), f.shade("stone", l), f.shade("stone", r), f.shade("stone", top, 1.15), f._uv("stone"))
	for side: Vector3 in [l, r]:
		var a := side + Vector3(0.0, 0.0, 0.3)
		var b := side + Vector3(0.0, 0.0, -0.58)
		var t0 := top + Vector3(0.0, 0.0, 0.3)
		var t1 := top + Vector3(0.0, 0.0, -0.58)
		f.tri(a, b, t0, Vector3(0.0, 2.3, -0.14), f.shade("stone", a), f.shade("stone", b), f.shade("stone", t0, 1.1), f._uv("stone"))
		f.tri(b, t1, t0, Vector3(0.0, 2.3, -0.14), f.shade("stone", b), f.shade("stone", t1, 1.1), f.shade("stone", t0, 1.1), f._uv("stone"))
	_letters(f, int(more["name"]))
	f.box(Vector3(0.0, 0.31, -0.24), Vector3(1.08, 0.4, 0.42), "stone", 0.88)      # the seat
	f.box(Vector3(0.0, 0.53, -0.22), Vector3(1.1, 0.06, 0.48), "stone", 1.05)
	f.box(Vector3(0.0, 0.18, SLAB_Z), Vector3(1.06, 0.52, 0.34), "stone", 0.8, Basis.IDENTITY, 0.94)      # and where it is laid down
	f.box(Vector3(0.0, 0.415, SLAB_Z), Vector3(1.32, 0.09, 0.46), "stone", 1.15, Basis.IDENTITY, 0.98)
	f.pole(Vector3(0.66, 1.3, 0.16), Vector3(0.66, 1.34, 0.32), 0.016, 0.014, "iron")      # theme-lint: ok (a palette role)
	f.lathe(PackedVector2Array([Vector2(0.0, 1.33), Vector2(0.05, 1.34), Vector2(0.085, 1.4), Vector2(0.075, 1.41), Vector2(0.0, 1.39)]), 12, "iron", 1.3, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.66, 0.0, 0.32)))      # theme-lint: ok (a palette role)


## The name: seven letters cut by a mason; scratched out by somebody who was no mason; or to be read again.
static func _letters(f: PoiFine, how: int) -> void:
	var tone := 0.5 if how != 2 else 1.5
	var role := "dark" if how != 2 else "gold"      # theme-lint: ok (a palette role)
	for q in 7:
		var x := -0.54 + 0.18 * float(q)
		if how == 1 and q not in [0, 6]:
			continue
		for s in 3:
			var a := [[0.0, -0.045, 0.0], [0.0, 0.045, 0.35 if q % 2 else -0.35], [0.05 - 0.1 * float(q % 2), 0.0, PI * 0.5]][s] as Array
			f.box(Vector3(x + float(a[1]), 2.14 + float(a[0]), 0.262), Vector3(0.022, 0.15 if s < 2 else 0.09, 0.012), role, tone, Basis(Vector3.BACK, float(a[2])))
	if how == 1:
		for q in 17:
			var x := -0.42 + 0.05 * float(q)
			f.box(Vector3(x, 2.14 + 0.03 * sin(float(q) * 4.1), 0.264), Vector3(0.014, 0.2 + 0.05 * sin(float(q) * 2.3), 0.014), "bone" if q % 3 else "dark", 0.9, Basis(Vector3.BACK, 0.7 * sin(float(q) * 1.7)))


static func _draw_table(f: PoiFine, _more: Dictionary) -> void:
	for e: float in [-1.0, 1.0]:
		f.box(Vector3(e * 0.72, -0.02, 0.0), Vector3(0.44, 0.3, 0.72), "stone", 0.75, Basis.IDENTITY, 0.94)
		f.box(Vector3(e * 0.72, 0.4, 0.0), Vector3(0.3, 0.6, 0.56), "stone", 0.9)
		f.box(Vector3(e * 0.72, 0.7, 0.0), Vector3(0.42, 0.08, 0.68), "stone", 0.8)
	f.box(Vector3(0.0, 0.765, 0.0), Vector3(2.1, 0.06, 0.78), "stone", 0.72)
	f.box(Vector3(0.0, 0.825, 0.0), Vector3(2.24, 0.07, 0.86), "stone", 1.12, Basis.IDENTITY, 0.985)
	f.cloth(3, 5, func(u: float, v: float) -> Vector3: return Vector3(1.0 - 0.16 * u, 0.868 + 0.03 * pow(absf(v - 0.5) * 2.0, 3.0), 0.12 + 0.26 * v), func(_u: float, v: float) -> String: return "bone" if int(v * 5.0) % 2 == 0 else "canvas")
	f.lathe(PackedVector2Array([Vector2(0.0, 0.86), Vector2(0.035, 0.86), Vector2(0.03, 0.91), Vector2(0.018, 0.92), Vector2(0.016, 0.9)]), 8, "dark", 1.0, 1.0, Transform3D(Basis.IDENTITY, Vector3(1.03, 0.0, 0.02)))


## A spoon, a little larger than life, or nobody would see it: its bowl, its stem, the leaf at its end.
static func _spoon(f: PoiFine, role: String, tone: float) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.02, 0.006), Vector2(0.038, 0.022), Vector2(0.034, 0.024), Vector2(0.018, 0.012), Vector2(0.0, 0.01)]), 12, role, tone, 1.4, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.1)))
	f.pole(Vector3(0.0, 0.022, 0.055), Vector3(0.0, 0.026, -0.14), 0.008, 0.007, role, tone * 0.92, 6)
	f.box(Vector3(0.0, 0.026, -0.155), Vector3(0.028, 0.01, 0.05), role, tone * 1.1)


static func _draw_silver(f: PoiFine, _more: Dictionary) -> void:
	_spoon(f, "bone", 1.35)
	f.box(Vector3(0.0, 0.032, -0.155), Vector3(0.012, 0.006, 0.026), "gold", 1.1)      # theme-lint: ok (a palette role)


static func _draw_horn(f: PoiFine, _more: Dictionary) -> void:
	_spoon(f, "plank", 0.62)


static func _draw_bell(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.1), Vector2(0.05, 0.02), Vector2(0.074, 0.0), Vector2(0.078, 0.012), Vector2(0.056, 0.05), Vector2(0.046, 0.1), Vector2(0.03, 0.125), Vector2(0.0, 0.13)]), 16, "gold", 0.95)      # theme-lint: ok (a palette role)
	f.lathe(PackedVector2Array([Vector2(0.079, 0.012), Vector2(0.066, 0.032)]), 16, "gold", 1.35)      # theme-lint: ok (a palette role)
	f.lathe(PackedVector2Array([Vector2(0.0, 0.125), Vector2(0.014, 0.13), Vector2(0.02, 0.15), Vector2(0.012, 0.168), Vector2(0.0, 0.17)]), 8, "gold", 0.8)      # theme-lint: ok (a palette role)


static func _draw_bowl(f: PoiFine, more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.055, 0.015), Vector2(0.11, 0.06), Vector2(0.12, 0.095), Vector2(0.11, 0.095), Vector2(0.09, 0.05), Vector2(0.0, 0.025)]), 18, "hide", 1.0)
	if bool(more["spoon"]):
		f.pole(Vector3(-0.02, 0.05, 0.0), Vector3(0.16, 0.17, 0.02), 0.01, 0.009, "plank", 0.6)


## A wall of small stones with a window or a fire in it, a flight of steps, a tree: eleven pieces that were one house.
static func _draw_piece(f: PoiFine, more: Dictionary) -> void:
	_piece(f, int(more["i"]), Vector3.ZERO)


static func _piece(f: PoiFine, i: int, o: Vector3) -> void:
	match i:
		0, 1:                                         # a hearth; an oven
			f.box(o + Vector3(0.0, 0.13, 0.0), Vector3(0.3, 0.26, 0.28), "stone", 1.1, Basis.IDENTITY, 0.96)
			if i == 0:
				f.box(o + Vector3(0.0, 0.1, 0.139), Vector3(0.17, 0.16, 0.012), "dark", 0.7)
				f.box(o + Vector3(0.0, 0.07, 0.146), Vector3(0.1, 0.08, 0.012), "ember", 1.3, Basis.IDENTITY, 0.4)
				f.box(o + Vector3(0.08, 0.33, -0.06), Vector3(0.08, 0.14, 0.08), "stone", 0.8)
			else:
				f.lathe(PackedVector2Array([Vector2(0.15, 0.26), Vector2(0.13, 0.33), Vector2(0.07, 0.38), Vector2(0.0, 0.39)]), 12, "stone", 0.95, 1.0, Transform3D(Basis.IDENTITY, o))
				f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.08, 0.0), Vector2(0.08, 0.01), Vector2(0.0, 0.012)]), 12, "dark", 0.7, 1.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), o + Vector3(0.0, 0.13, 0.136)))
				f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.0, 0.01)]), 10, "ember", 1.3, 1.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), o + Vector3(0.0, 0.11, 0.15)))
		2, 3, 4:                                      # rooms with a window
			f.box(o + Vector3(0.0, 0.13, 0.0), Vector3(0.3, 0.26, 0.28), "wall", [1.05, 0.88, 0.95][i - 2])
			if i < 4:
				f.box(o + Vector3(0.0, 0.14, 0.141), Vector3(0.15, 0.13, 0.01), "timber", 0.8)
				for e: float in [-1.0, 1.0]:
					f.box(o + Vector3(e * 0.035, 0.14, 0.147), Vector3(0.055, 0.1, 0.01), "lamp", 0.9)
					f.box(o + Vector3(e * 0.1, 0.14, 0.15), Vector3(0.05, 0.13, 0.012), "door", 0.9 if i == 2 else 1.3)
			else:
				f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.06, 0.012), Vector2(0.0, 0.014)]), 12, "lamp", 0.9, 1.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), o + Vector3(0.0, 0.15, 0.138)))
				for e: float in [-1.0, 1.0]:
					f.box(o + Vector3(e * 0.09, 0.33, 0.0), Vector3(0.24, 0.025, 0.32), "roof", 1.0, Basis(Vector3.BACK, -e * 0.75))
		5:                                            # the staircase
			for q in 5:
				f.box(o + Vector3(-0.12 + 0.06 * float(q), 0.03 + 0.03 * float(q), 0.0), Vector3(0.06, 0.06 + 0.06 * float(q), 0.2), "plank", 0.85 + 0.07 * float(q % 2))
			f.pole(o + Vector3(-0.13, 0.22, 0.09), o + Vector3(0.13, 0.46, 0.09), 0.01, 0.01, "timber")
			for q in 3:
				f.pole(o + Vector3(-0.12 + 0.12 * float(q), 0.05 + 0.11 * float(q), 0.09), o + Vector3(-0.12 + 0.12 * float(q), 0.23 + 0.11 * float(q), 0.09), 0.006, 0.006, "timber")
		6:                                            # the ladder
			for e: float in [-1.0, 1.0]:
				f.pole(o + Vector3(e * 0.06, 0.0, 0.1), o + Vector3(e * 0.05, 0.44, -0.06), 0.011, 0.01, "timber")
			for q in 5:
				var t := 0.12 + 0.19 * float(q)
				f.pole(o + Vector3(-0.06, 0.44 * t, 0.1 - 0.16 * t), o + Vector3(0.06, 0.44 * t, 0.1 - 0.16 * t), 0.008, 0.008, "plank")
		7:                                            # the cellar: a low vault with casks in it
			f.box(o + Vector3(0.0, 0.09, -0.02), Vector3(0.32, 0.18, 0.26), "stone", 0.62)
			f.box(o + Vector3(0.0, 0.075, 0.112), Vector3(0.22, 0.13, 0.012), "dark", 0.7, Basis.IDENTITY, 0.75)
			for e: float in [-1.0, 1.0]:
				f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.042, 0.03), Vector2(0.036, 0.06), Vector2(0.0, 0.06)]), 10, "plank", 0.9, 1.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), o + Vector3(e * 0.05, 0.05, 0.11)))
		8:                                            # the stable, its half door shut
			f.box(o + Vector3(0.0, 0.11, 0.0), Vector3(0.3, 0.22, 0.26), "timber", 1.0)
			f.box(o + Vector3(0.0, 0.11, 0.132), Vector3(0.13, 0.18, 0.01), "dark", 0.7)
			f.box(o + Vector3(0.0, 0.065, 0.14), Vector3(0.14, 0.1, 0.014), "plank", 1.2)
			f.box(o + Vector3(0.0, 0.245, 0.0), Vector3(0.36, 0.05, 0.34), "straw", 0.95, Basis.IDENTITY, 0.7)
		9:                                            # the well
			f.lathe(PackedVector2Array([Vector2(0.1, 0.0), Vector2(0.1, 0.13), Vector2(0.075, 0.13), Vector2(0.075, 0.06), Vector2(0.0, 0.06)]), 14, "stone", 0.95, 1.0, Transform3D(Basis.IDENTITY, o))
			for e: float in [-1.0, 1.0]:
				f.pole(o + Vector3(e * 0.09, 0.1, 0.0), o + Vector3(e * 0.09, 0.32, 0.0), 0.01, 0.009, "timber")
			f.pole(o + Vector3(-0.11, 0.29, 0.0), o + Vector3(0.13, 0.29, 0.0), 0.013, 0.013, "plank")
			f.pole(o + Vector3(0.0, 0.29, 0.0), o + Vector3(0.0, 0.14, 0.0), 0.004, 0.004, "rope")
		_:                                            # the pear tree, with its pears
			f.pole(o, o + Vector3(0.01, 0.22, 0.0), 0.022, 0.014, "bark")
			for q in 3:
				var a := TAU * float(q) / 3.0
				f.lathe(PackedVector2Array([Vector2(0.0, -0.06), Vector2(0.075, -0.03), Vector2(0.09, 0.02), Vector2(0.05, 0.08), Vector2(0.0, 0.1)]), 8, "moss", 1.5 + 0.2 * float(q), 1.0, Transform3D(Basis.IDENTITY, o + Vector3(sin(a) * 0.05, 0.27 + 0.05 * float(q), cos(a) * 0.05)))
			for q in 6:
				var a := float(q) * 2.4
				f.lathe(PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.014, -0.012), Vector2(0.006, 0.012), Vector2(0.0, 0.014)]), 6, "gold", 1.1, 1.0, Transform3D(Basis.IDENTITY, o + Vector3(sin(a) * 0.12, 0.25 + 0.02 * float(q), cos(a) * 0.12)))      # theme-lint: ok (a palette role)


static func _draw_whole(f: PoiFine, _more: Dictionary) -> void:
	for r: Array in [[7, -0.15, 0.0], [0, -0.3, 0.02], [1, 0.32, 0.0], [2, 0.0, 0.02], [8, -0.62, 0.0]]:
		_piece(f, int(r[0]), Vector3(float(r[1]), 0.02 if int(r[0]) != 7 else 0.0, float(r[2])))
	_piece(f, 3, Vector3(-0.3, 0.28, 0.0))
	_piece(f, 4, Vector3(0.0, 0.28, 0.02))
	f.box(Vector3(-0.3, 0.56, 0.0), Vector3(0.36, 0.05, 0.36), "roof", 1.0, Basis.IDENTITY, 0.8)
	_piece(f, 5, Vector3(0.33, 0.0, 0.3))
	_piece(f, 6, Vector3(-0.62, 0.02, 0.22))
	_piece(f, 9, Vector3(0.66, 0.0, 0.2))
	_piece(f, 10, Vector3(0.68, 0.0, -0.18))


## The fewest of his own things that make the shares whole numbers, for the walkthrough and for nobody else; -1: none up to ten.
static func lent(things: int, shares: Array) -> int:
	for own in 11:
		var n := things + own
		if shares.all(func(p: Variant) -> bool: return n % int(p) == 0):
			var sum := 0
			for p: Variant in shares:
				sum += n / int(p)
			if sum == things:
				return own
	return -1

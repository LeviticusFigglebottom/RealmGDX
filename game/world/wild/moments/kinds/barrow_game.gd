extends RefCounted
## WIP (1 January): never compiled, and nothing uses it yet; barrow.gd is unchanged. Nine boards for the barrow's own tales, a people a game:
## what a step does, and nothing of how it looks, so that a search can play it (MomentBoard.search). tools/moments/barrow_boards.py has the same
## rules and solves eight of the boards. Seven lines of seven, far edge to near: " " no stone, "." a stone, "@" where he begins, "o" where he
## wants to be, "#" a stone that is taken. The other letters:
##   hunt    a: a raider. Each of his steps brings them all one stone nearer (along the longer distance); out is only at an "o"; a "#" bars them too
##   push    c: a cow. Whoever walks at her drives her one stone on; all of them are to stand on an "o", and over the edge she is gone
##   once    no stone bears twice: he goes over all of them, and comes to an end on the last
##   watch   n e s w: a guard and where he looks, `see` stones far. After each step all of them turn a quarter to the right; he is not to be seen
##   cups    1 to 4: from a stone one goes straight on as many stones as it says. `first`: from "@"; `most`: so many goes
##   ember   h: a cold hearth. What he carries lives for `lasts` steps, and is fresh again at each hearth that he lights; all are to burn
##   horse   f: a cloth. He goes two stones on and one aside; all the cloths, in `most` goes
##   sleep   x: somebody asleep under a stone. Each stone tells how many lie round it, over the corners as well; "o" is where he wants to be
##   river   "~" water, c: a canoe. After each step every row of them goes one on (`drift`), and he with his; over the edge he is carried away
## A state: [where he is, where they are, 0 it goes on | 1 done | 2 lost, [what is left, which of `marks` are done]].

## To go into data/surfacing/moments/barrow.json, `peoples`, when the tales are written. `steps`: the fewest there are, as the search found them.
const BOARDS := {
	"fjordfolk": {"game": "hunt", "steps": 8, "board": ["o.....o", "..a.a..", "a.#....", "...@...", "....#..", "....a..", "oa....o"]},
	"clanfolk": {"game": "push", "steps": 12, "board": ["..ooo..", ".......", "....c..", ".#...#.", "..c....", ".......", "...@..."]},
	"fenfolk": {"game": "once", "steps": 16, "board": ["       ", "       ", "  ..   ", "....   ", ".. ..  ", "..  .  ", ".@ ..  "]},
	"imperial": {"game": "watch", "steps": 8, "see": 3, "board": ["...o...", ".s.....", ".......", ".s.....", "...e..w", "..n....", "...@..."]},
	"wellfolk": {"game": "cups", "steps": 8, "first": 2, "most": 12, "board": ["3112222", "3231231", "3243323", "432o321", "2421232", "2314332", "@231223"]},
	"forgefolk": {"game": "ember", "steps": 15, "lasts": 5, "board": [".h...#.", ".......", ".#h.#..", "...@...", "...hh..", "......#", ".hh.##."]},
	"steppe_riders": {"game": "horse", "steps": 8, "most": 11, "board": ["#f....#", ".......", ".f.....", "...f...", ".#.#...", "f......", "..#@..."]},
	"hedgefolk": {"game": "sleep", "steps": 12, "board": ["..xo...", "x......", "...xxx.", ".x.x...", "..x....", ".x.....", "...@..."]},
	"canopy_kin": {"game": "river", "steps": 8, "drift": [0, -1, 1, -1, 1, 1, 0], "board": ["ooooooo", "c~~~~cc", "cc~c~~~", "~~cc~c~", "~cc~c~~", "c~cc~~~", "...@..."]},
}

const STEPS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const LEAPS: Array[Vector2i] = [Vector2i(2, 1), Vector2i(2, -1), Vector2i(-2, 1), Vector2i(-2, -1), Vector2i(1, 2), Vector2i(1, -2), Vector2i(-1, 2), Vector2i(-1, -2)]
const LOOKS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const HALF := 3

var way := ""
var fields: Dictionary = {}                # Vector2i -> its letter
var king := Vector2i.ZERO
var men: Array[Vector2i] = []
var faces: Array[int] = []                 # watch: the guards' looks at the beginning, 0 to the far edge, 1 to the right ...
var marks: Array[Vector2i] = []            # hearths, cloths; once: all its stones
var row: Dictionary = {}


func _init(p_row: Dictionary) -> void:
	row = p_row
	way = String(row["game"])
	var lines: Array = row["board"]
	for y in lines.size():
		var line := String(lines[y])
		for x in line.length():
			var ch := line.substr(x, 1)
			var f := Vector2i(x - HALF, y - HALF)
			if ch == " ":
				continue
			fields[f] = ch
			if ch == "@":
				king = f
			elif way == "hunt" and ch == "a" or way in ["push", "river"] and ch == "c" or way == "watch" and ch in ["n", "e", "s", "w"]:
				men.append(f)
				if way == "watch":
					faces.append(["n", "e", "s", "w"].find(ch))
			if way == "once" or way in ["ember", "horse"] and ch in ["h", "f"]:
				marks.append(f)


func number(key: String) -> int:
	return int(row.get(key, 0))


func start() -> Array:
	var left: int = number("lasts") if way == "ember" else number("most")
	return [king, men.duplicate(), 0, [left, 0]]


func moves() -> Array[Vector2i]:
	return LEAPS if way == "horse" else STEPS


## Where a move takes him from there.
func target(s: Array, mv: Vector2i) -> Vector2i:
	var k: Vector2i = s[0]
	return k + mv * (_says(k) if way == "cups" else 1)


func _says(f: Vector2i) -> int:
	var ch := String(fields.get(f, "0"))
	return int(ch) if ch.is_valid_int() else number("first")


## Is there a stone that one may step on at all? (A river has no stones, and lets one fall in.)
func stands(f: Vector2i) -> bool:
	return fields.has(f) and String(fields[f]) != "#"


func _all() -> int:
	return (1 << marks.size()) - 1


## The state after that move, null where he cannot make it.
func play(s: Array, mv: Vector2i) -> Variant:
	if int(s[2]) != 0:
		return null
	var k := target(s, mv)
	if not stands(k):
		return null
	var them: Array[Vector2i] = []
	them.assign(s[1])
	var left: int = s[3][0]
	var done: int = s[3][1]
	var ch := String(fields[k])
	match way:
		"hunt":
			if them.has(k):
				return null
			if ch == "o":
				return [k, them, 1, [left, done]]
			for i in them.size():
				var d := k - them[i]
				var to: Vector2i = them[i] + (Vector2i(signi(d.x), 0) if absi(d.x) > absi(d.y) else Vector2i(0, signi(d.y)))
				if not them.has(to) and stands(to) and String(fields[to]) != "o":
					them[i] = to
			return [k, them, 2 if them.has(k) else 0, [left, done]]
		"push":
			var at := them.find(k)
			if at >= 0:
				var on := k + mv
				if them.has(on) or String(fields.get(on, "")) == "#":
					return null
				them[at] = on
				if not fields.has(on):
					return [k, them, 2, [left, done]]
			return [k, them, 1 if them.all(func(f: Vector2i) -> bool: return String(fields[f]) == "o") else 0, [left, done]]
		"once":
			if done >> marks.find(k) & 1:
				return null
			done |= 1 << marks.find(s[0])
			if (done | 1 << marks.find(k)) == _all():
				return [k, them, 1, [left, done]]
			var stuck := not STEPS.any(func(w: Vector2i) -> bool: return stands(k + w) and not (done >> marks.find(k + w) & 1))
			return [k, them, 2 if stuck else 0, [left, done]]
		"watch":
			if them.has(k):
				return null
			var turned := (left + 1) % 4
			return [k, them, 2 if seen_by(k, turned) >= 0 else (1 if ch == "o" else 0), [turned, done]]
		"cups":
			if ch == "o":
				return [k, them, 1, [left - 1, done]]
			return [k, them, 2 if left <= 1 else 0, [left - 1, done]]
		"ember", "horse":
			left -= 1
			var n := marks.find(k)
			if n >= 0 and not (done >> n & 1):
				done |= 1 << n
				if way == "ember":
					left = number("lasts")
			return [k, them, 1 if done == _all() else (2 if left <= 0 else 0), [left, done]]
		"sleep":
			return [k, them, 2 if ch == "x" else (1 if ch == "o" else 0), [left, done]]
		"river":
			if ch == "o":
				return [k, them, 1, [left, done]]
			if ch != "." and ch != "@" and not them.has(k):
				return [k, them, 2, [left, done]]
			for i in them.size():
				them[i].x = posmod(them[i].x + drift(them[i].y) + HALF, 2 * HALF + 1) - HALF
			k.x += drift(k.y)
			return [k, them, 2 if absi(k.x) > HALF else 0, [left, done]]
	return null


## Which way the canoes of that row go.
func drift(y: int) -> int:
	return int((row.get("drift", []) as Array)[y + HALF]) if row.has("drift") else 0


## The guard who sees that stone when they have turned so often; -1 nobody.
func seen_by(f: Vector2i, turned: int) -> int:
	for i in men.size():
		if f in sight(i, turned):
			return i
	return -1


func sight(i: int, turned: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for n in range(1, number("see") + 1):
		var f := men[i] + LOOKS[(faces[i] + turned) % 4] * n
		if fields.has(f):
			out.append(f)
	return out


## How many sleep round that stone.
func breathes(f: Vector2i) -> int:
	var n := 0
	for x in range(-1, 2):
		for y in range(-1, 2):
			n += 1 if String(fields.get(f + Vector2i(x, y), "")) == "x" and Vector2i(x, y) != Vector2i.ZERO else 0
	return n

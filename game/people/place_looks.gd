class_name PlaceLooks
extends RefCounted
## Nobody is his neighbour's twin. Those who live in one place are dressed from one wardrobe, so two of an age and a sex
## with the hair of one family can draw the same gown; here each, in the order of the place's list, keeps the clothes he drew
## unless somebody near his home already goes in them with that hair, and then takes the next of his people's colours (and,
## when those are used up, another hat). Hair and face are never touched: kin still look like kin.
##
## Pure: the same list gives the same turns, on any run and after any load, so nothing is saved. Person: NpcAssembler.look_for's
## fields; the turn goes into them as `turn` and is read by FigureGarb. Safe on a worker once the culture is warm.

const NEAR := 40.0              # m between two homes: nearer than this nobody should be alike ...
const FAR_COST := 0.05          # ... and farther off it hardly matters, however many they are
const TOGETHER := 12.0          # m between where two have their day (a shop's door, a stall, the well): side by side, and worse than alike next door
const TOGETHER_COST := 2.0
## Colours nobody tells apart across a square: alike, if less so than the very same.
const KIN := {"snow": "light", "cream": "light", "ivory": "light", "undyed": "light", "linen": "light", "sand": "light", "mossy": "green", "forest": "green",
	"navy": "blue", "indigo": "blue", "teal": "teal", "turquoise": "teal", "heath": "heath", "heather": "heath", "ink": "dark", "dusk": "dark"}
const KIN_COST := 0.1
const HAT_COST := 0.5


## One turn a person. `people`: [[person, ctx], ...]; `homes`: where each lives (m); `days`: where each is by day, some
## places or none. A person with `alike` set is let look as he will; one with `as_is` keeps his clothes (his own `turn`, 0 without) and
## the others mind them.
static func turns(people: Array, homes: PackedVector2Array, days: Array = []) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(people.size())
	var worn := {}              # sex, age and hair -> [[person's number, cloth, hat], ...] of those already dressed
	var order := range(people.size())
	order.sort_custom(func(x: int, y: int) -> bool:
		var fx := bool(people[x][0].get("as_is", false))
		return x < y if fx == bool(people[y][0].get("as_is", false)) else fx)
	for i: int in order:
		var p: Dictionary = people[i][0]
		var look := NpcAssembler.look_for(p, people[i][1])
		var known := {}
		var got := FigureGarb.seen(look, 0, known)
		if got.is_empty() or p.get("alike", false):
			continue
		var near: Array = worn.get_or_add(sort_of(look), [])
		if p.get("as_is", false):
			out[i] = int(p.get("turn", 0))
			got = FigureGarb.seen(look, out[i], known)
		else:
			# what each colour, each family of colours and each colour with its hat would cost him
			var by := {}
			for o: Array in near:
				var c := _near(homes[i].distance_to(homes[o[0]]))
				if not days.is_empty():
					c += _together(days[i], days[o[0]])
				by[o[1]] = float(by.get(o[1], 0.0)) + c
				by[o[1] + "/" + o[2]] = float(by.get(o[1] + "/" + o[2], 0.0)) + c * HAT_COST
				if KIN.has(o[1]):
					by["~" + KIN[o[1]]] = float(by.get("~" + KIN[o[1]], 0.0)) + c * KIN_COST
			var best := INF
			for t in int(got["turns"]):
				var s := FigureGarb.seen(look, t, known)
				var c: float = by.get(s["cloth"], 0.0) + by.get(s["cloth"] + "/" + s["hat"], 0.0) + by.get("~" + String(KIN.get(s["cloth"], "")), 0.0)
				if c < best - 0.0001:
					best = c
					got = s
					out[i] = t
				if c <= 0.0:
					break
		near.append([i, got["cloth"], got["hat"]])
	return out


static func _near(m: float) -> float:
	return (1.0 if m <= NEAR else FAR_COST) / (1.0 + m / NEAR)


static func _together(a: PackedVector2Array, b: PackedVector2Array) -> float:
	for p in a:
		for q in b:
			if p.distance_squared_to(q) < TOGETHER * TOGETHER:
				return TOGETHER_COST
	return 0.0


## Those who could be taken for each other but for their clothes: of one sex, both grown or both children, and of one hair.
static func sort_of(look: NpcLook) -> String:
	return "%s|%s|%s" % [look.recipe.get(&"sex", "m"), String(look.recipe.get(&"age_band", "adult")) == "child", look.slot(&"hair")]

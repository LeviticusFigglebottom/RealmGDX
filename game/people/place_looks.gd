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
## Colours nobody tells apart across a square: alike, if less so than the very same.
const KIN := {"snow": "light", "cream": "light", "ivory": "light", "undyed": "light", "linen": "light", "sand": "light", "mossy": "green", "forest": "green",
	"navy": "blue", "indigo": "blue", "teal": "teal", "turquoise": "teal", "heath": "heath", "heather": "heath", "ink": "dark", "dusk": "dark"}
const KIN_COST := 0.1
const HAT_COST := 0.5


## One turn a person. `people`: [[person, ctx], ...]; `homes`: where each lives (m). One with `alike` set is let look as he will.
static func turns(people: Array, homes: PackedVector2Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(people.size())
	var worn := {}              # sex, age and hair -> [[home, cloth, hat], ...] of those already dressed
	for i in people.size():
		var p: Dictionary = people[i][0]
		var look := NpcAssembler.look_for(p, people[i][1])
		var first := FigureGarb.seen(look, 0)
		if first.is_empty() or p.get("alike", false):
			continue
		var near: Array = worn.get_or_add(sort_of(look), [])
		var best := INF
		var got := first
		for t in int(first["turns"]):
			var s := first if t == 0 else FigureGarb.seen(look, t)
			var c := 0.0
			for o: Array in near:
				var like := 1.0 if o[1] == s["cloth"] else KIN_COST if KIN.has(o[1]) and KIN[o[1]] == KIN.get(s["cloth"], "") else 0.0
				if like > 0.0:
					c += like * (1.0 + (HAT_COST if o[2] == s["hat"] else 0.0)) * _near(homes[i].distance_to(o[0]))
			if c < best - 0.0001:
				best = c
				got = s
				out[i] = t
			if c <= 0.0:
				break
		near.append([homes[i], got["cloth"], got["hat"]])
	return out


static func _near(m: float) -> float:
	return (1.0 if m <= NEAR else FAR_COST) / (1.0 + m / NEAR)


## Those who could be taken for each other but for their clothes: of one sex, both grown or both children, and of one hair.
static func sort_of(look: NpcLook) -> String:
	return "%s|%s|%s" % [look.recipe.get(&"sex", "m"), String(look.recipe.get(&"age_band", "adult")) == "child", look.slot(&"hair")]

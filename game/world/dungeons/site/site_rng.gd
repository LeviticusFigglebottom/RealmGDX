class_name SiteRng
extends RefCounted
## A counter-based draw cursor for site dungeon planning: every draw is RealmRng on STREAM_CNT_DUNGEON_PLAN keyed by
## the plan's own seed (never a world seed, GAME_PLAN 3.3), a context key and a running counter. Two cursors with the
## same (seed, key) give the same sequence; a cursor never touches global RNG (raw_rng_lint clean).

var seed := 0
var key := 0
var n := 0


func _init(p_seed: int = 0, p_key: int = 0) -> void:
	seed = p_seed
	key = p_key


## A child cursor for a sub-context (a level, a room): its sequence does not shift when the parent draws more.
func fork(sub: int) -> SiteRng:
	return SiteRng.new(seed, RealmRng.splitmix64(key * 1000003 + sub))


func i(lo: int, hi: int) -> int:
	n += 1
	return RealmRng.draw_int_range(seed, key, RealmRng.STREAM_CNT_DUNGEON_PLAN, 0x5D, n, lo, hi)


func ir(pair: Variant) -> int:
	if pair is Array and (pair as Array).size() >= 2:
		return i(int(pair[0]), int(pair[1]))
	return int(pair) if (pair is int or pair is float) else 0


func f() -> float:
	n += 1
	return RealmRng.draw_f01(seed, key, RealmRng.STREAM_CNT_DUNGEON_PLAN, 0x5E, n)


func chance(p: float) -> bool:
	return f() < p


## A key of `weights` ({id: weight}), chosen by weight; keys are sorted first so dictionary order never matters.
func pick_w(weights: Variant) -> String:
	if not (weights is Dictionary) or (weights as Dictionary).is_empty():
		return ""
	var ks: Array = (weights as Dictionary).keys()
	ks.sort()
	var ws: Array = []
	for k: Variant in ks:
		ws.append(float(weights[k]))
	n += 1
	var idx := RealmRng.pick_weighted(ws, seed, key, RealmRng.STREAM_CNT_DUNGEON_PLAN, 0x5F, n)
	return String(ks[maxi(idx, 0)])


func pick(items: Array) -> Variant:
	if items.is_empty():
		return null
	return items[i(0, items.size() - 1)]


## Fisher-Yates on a copy.
func shuffled(items: Array) -> Array:
	var a := items.duplicate()
	for k in range(a.size() - 1, 0, -1):
		var j := i(0, k)
		var t: Variant = a[k]
		a[k] = a[j]
		a[j] = t
	return a

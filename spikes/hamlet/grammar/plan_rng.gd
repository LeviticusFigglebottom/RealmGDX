class_name PlanRng
extends RefCounted
## Counter-based draws for a planner (SIM_CONTRACT §4.4: planners draw from PlanRng(plan_seed)).
## Every decision names its own stream, so adding or removing a draw never moves any other draw:
## draw(name, n) = splitmix64(plan_seed ^ hash(name) ^ n * golden). Pure function, no state.

var seed := 0


func _init(plan_seed: int) -> void:
	seed = plan_seed


## SplitMix64 finaliser on a 64-bit two's-complement int (GDScript ints wrap on overflow).
static func mix(x: int) -> int:
	var z := x
	z = (z ^ ((z >> 30) & 0x3FFFFFFFF)) * -4658895280553007687        # 0xbf58476d1ce4e5b9
	z = (z ^ ((z >> 27) & 0x1FFFFFFFFF)) * -7723592293110705685       # 0x94d049bb133111eb
	return z ^ ((z >> 31) & 0x1FFFFFFFF)


## Portable 64-bit FNV-1a over UTF-8 bytes (engine-version & architecture invariant; avoids Godot String.hash()).
static func hash_str64(s: String) -> int:
	var h := -3750763034362895579          # 0xcbf29ce484222325
	for b in s.to_utf8_buffer():
		h = (h ^ int(b)) * 1099511628211
	return h


func u(name: String, n := 0) -> int:
	return mix(seed * -7046029254386353131 + hash_str64(name) * 0x632BE59BD9B4E019 + n * 0x2545F4914F6CDD1D + 0x1B873593)


## [0, 1)
func f(name: String, n := 0) -> float:
	return float((u(name, n) >> 11) & 0x1FFFFFFFFFFFFF) / 9007199254740992.0


## [lo, hi] inclusive
func i(name: String, lo: int, hi: int, n := 0) -> int:
	if hi <= lo:
		return lo
	return lo + int(f(name, n) * float(hi - lo + 1))


func chance(name: String, p: float, n := 0) -> bool:
	return f(name, n) < p


func pick(name: String, a: Array, n := 0) -> Variant:
	return a[i(name, 0, a.size() - 1, n)] if not a.is_empty() else null


## Weighted pick over {key: weight}; keys are sorted first so the dictionary's order never matters.
func wpick(name: String, weights: Dictionary, n := 0) -> Variant:
	var keys: Array = weights.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
	var total := 0.0
	for k: Variant in keys:
		total += maxf(0.0, float(weights[k]))
	if total <= 0.0:
		return keys[0] if not keys.is_empty() else null
	var r := f(name, n) * total
	for k: Variant in keys:
		r -= maxf(0.0, float(weights[k]))
		if r < 0.0:
			return k
	return keys[-1]


## A RandomNumberGenerator for reused code that wants one (BuildingPlan._facade), seeded from a named stream.
func rng(name: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = u(name)
	return r

class_name PeopleRng
extends RefCounted
## Counter-based RNG exactly as SIM_CONTRACT §4.1/§4.2 (chained SplitMix64 finaliser), in GDScript, for the
## people/dialogue stub store. When the Chronicle binding exposes `ChronicleRng`, callers switch to it; the
## numbers are identical (tests/test_rng.gd checks reference values computed in Python).
##
## GDScript ints are signed 64-bit and multiplication wraps, so the u64 maths works on the bit pattern;
## right shifts are made logical with a mask.

# Stream constants (SIM_CONTRACT §4.3; append-only, values fixed by the contract).
const GEN_TRAITS := 0x0202
const GEN_QUIRKS := 0x0203
const GEN_BACKGROUND := 0x0209
const PPL_DECISION := 0x0501
const PPL_OPINION := 0x0502
const PPL_MEMORY := 0x0503
const PPL_RUMOUR := 0x0504
const PPL_SCHEDULE := 0x0505
const PPL_CATCHUP := 0x0506
const PPL_LIE := 0x0507
const PPL_WITNESS := 0x0508
const POL_JUSTICE := 0x0608
const TRV_DEFEAT := 0x0C03

const _K1 := -7046029254386353131   # 0x9E3779B97F4A7C15 as i64
const _K2 := -4658895280553007687   # 0xBF58476D1CE4E5B9
const _K3 := -7723592293110705685   # 0x94D049BB133111EB
const _RELM := 0x52454C4D5F524E47    # "RELM_RNG"
const _S := preload("res://people/people_rng.gd")


static func shr(x: int, n: int) -> int:
	var zzt := Time.get_ticks_usec()
	if n <= 0:
		return x
	zzt = LoadTrace.zz(zzt, "people_rng.gd shr:35")
	return (x >> n) & ((1 << (64 - n)) - 1)


static func mix64(z: int) -> int:
	var zzt := Time.get_ticks_usec()
	z = z + _K1
	zzt = LoadTrace.zz(zzt, "people_rng.gd mix64:40")
	z = (z ^ shr(z, 30)) * _K2
	zzt = LoadTrace.zz(zzt, "people_rng.gd mix64:41")
	z = (z ^ shr(z, 27)) * _K3
	zzt = LoadTrace.zz(zzt, "people_rng.gd mix64:42")
	return z ^ shr(z, 31)


## rng(world_seed, entity, stream, key, n) -> u64 bit pattern (SIM_CONTRACT §4.1; salt 0 by default).
static func rng(seed: int, entity: int, stream: int, key: int, n: int, salt: int = 0) -> int:
	var zzt := Time.get_ticks_usec()
	var h := mix64(seed ^ _RELM)
	zzt = LoadTrace.zz(zzt, "people_rng.gd rng:48")
	h = mix64(h ^ entity)
	zzt = LoadTrace.zz(zzt, "people_rng.gd rng:49")
	h = mix64(h ^ ((stream << 48) | ((salt & 0xFFFFFFFF) << 16) | shr(n, 16)))
	zzt = LoadTrace.zz(zzt, "people_rng.gd rng:50")
	h = mix64(h ^ key)
	zzt = LoadTrace.zz(zzt, "people_rng.gd rng:51")
	return mix64(h ^ (n & 0xFFFF))


## High 32 bits as a non-negative int.
static func u32(h: int) -> int:
	var zzt := Time.get_ticks_usec()
	return shr(h, 32)


## [0, 1) from the high 32 bits (display/local use; sim code compares u32s).
static func unit(h: int) -> float:
	var zzt := Time.get_ticks_usec()
	return float(u32(h)) / 4294967296.0


## Lemire bound (§4.2): (u32 * bound) >> 32.
static func below(h: int, bound: int) -> int:
	var zzt := Time.get_ticks_usec()
	if bound <= 0:
		return 0
	zzt = LoadTrace.zz(zzt, "people_rng.gd below:68")
	return shr(u32(h) * bound, 32)


## Integer chance in permille: true when below(1000) < p_permille.
static func chance_pm(h: int, p_permille: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return below(h, 1000) < p_permille


## A cursor over one (seed, entity, stream, key), n incrementing (the RngCursor of §8.1).
class Cursor:
	var seed: int
	var entity: int
	var stream: int
	var key: int
	var n := 0

	func _init(p_seed: int, p_entity: int, p_stream: int, p_key: int) -> void:
		seed = p_seed
		entity = p_entity
		stream = p_stream
		key = p_key

	func next() -> int:
		var h := _S.rng(seed, entity, stream, key, n)
		n += 1
		return h

	func below(bound: int) -> int:
		return _S.below(next(), bound)

	func range_i(lo: int, hi: int) -> int:
		return lo + below(hi - lo + 1)

	func unit() -> float:
		return _S.unit(next())

	func chance_pm(p_permille: int) -> bool:
		return below(1000) < p_permille

	## Irwin-Hall bell, integer: sum of 4 below(spread*2+1)-ish draws centred on 0; range ±2*spread.
	func bell_i(spread: int) -> int:
		var s := 0
		for i in 4:
			s += below(65536)
		return ((s - 131072) * spread) >> 16

	## Index of a weighted pick over non-negative integer weights (zero total -> 0).
	func pick_weighted(w: Array) -> int:
		var tot := 0
		for x in w:
			tot += maxi(int(x), 0)
		if tot <= 0:
			return 0
		var r := below(tot)
		var acc := 0
		for i in w.size():
			acc += maxi(int(w[i]), 0)
			if r < acc:
				return i
		return w.size() - 1


## A local (non-sim) generator seeded from mix64 (dialogue.lines / bubble.local). Deterministic per seed.
class Local:
	var state: int

	func _init(p_seed: int) -> void:
		state = _S.mix64(p_seed)

	func next() -> int:
		state = _S.mix64(state)
		return state

	func unit() -> float:
		return _S.unit(next())

	func below(bound: int) -> int:
		return _S.below(next(), bound)

	func chance(p: float) -> bool:
		return unit() < p


## Stable 64-bit hash of a string (FNV-1a over UTF-8) for seeding (topic ids, symbols).
static func hash_str(s: String) -> int:
	var zzt := Time.get_ticks_usec()
	var h := -3750763034362895579   # 0xcbf29ce484222325
	zzt = LoadTrace.zz(zzt, "people_rng.gd hash_str:154")
	for b in s.to_utf8_buffer():
		h = (h ^ b) * 1099511628211
	zzt = LoadTrace.zz(zzt, "people_rng.gd hash_str:156")
	return h

class_name Lap
extends RefCounted
## Measuring only: how long each marked statement took, all together, and the longest.
static var us := {}


static func at(whose: String, from: int) -> int:
	var now := Time.get_ticks_usec()
	if now - from > 60000:
		print("LONG %.1f ms at %.1f s: %s" % [(now - from) / 1000.0, now / 1000000.0, whose])
	var r: Variant = us.get(whose)
	if r == null:
		us[whose] = [now - from, 1, now - from]
	else:
		r[0] += now - from
		r[1] += 1
		r[2] = maxi(r[2], now - from)
	return Time.get_ticks_usec()


static func tell(frames: float) -> void:
	var ks := us.keys()
	ks.sort_custom(func(a: String, b: String) -> bool: return us[a][0] > us[b][0])
	for k: String in ks.slice(0, 170):
		print("LAP %7.3f ms a frame, %7.0f times, %6.1f ms at most  %s" % [us[k][0] / frames / 1000.0, us[k][1], us[k][2] / 1000.0, k])

extends RefCounted
## clocks for the measuring: P = key -> [whole us, own us, calls]; F = key -> own us of this frame
static var P := {}
static var F := {}
static var S := PackedInt64Array()
static var M := OS.get_main_thread_id()
static func a() -> int:
	if OS.get_thread_caller_id() != M:
		return 0
	S.append(0)
	return Time.get_ticks_usec()
static func b(k: String, t: int) -> void:
	if t == 0 or S.is_empty():
		return
	var d := Time.get_ticks_usec() - t
	var own := d - S[-1]
	S.remove_at(S.size() - 1)
	if not S.is_empty():
		S[-1] += d
	var e: Array = P.get_or_add(k, [0, 0, 0])
	e[0] += d
	e[1] += own
	e[2] += 1
	F[k] = F.get(k, 0) + own

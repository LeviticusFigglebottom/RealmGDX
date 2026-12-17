class_name LoadTrace
extends RefCounted
## Fine load-phase timings (b-load): code under a scene load calls `LoadTrace.add(tag, t0_usec)` at the end of a
## step and tools/visual_audit/load_phases.gd prints the totals. Main thread only (a static dictionary, no lock);
## a step that runs on workers is timed around its wait on the main thread. Costs one dictionary write per step.

static var spans := {}   # tag -> total ms (float) since the last reset()


static func add(tag: String, t0_usec: int) -> void:
	spans[tag] = float(spans.get(tag, 0.0)) + float(Time.get_ticks_usec() - t0_usec) / 1000.0


static func reset() -> void:
	spans.clear()


## Rounded copy for printing.
static func snapshot() -> Dictionary:
	var out := {}
	for k: String in spans:
		out[k] = snappedf(float(spans[k]), 0.1)
	return out

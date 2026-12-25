extends RefCounted
## A brake for layout work that a layout change asks for (docs/cloud/t/UI_SCALE.md). A page that fits itself again when its
## minimum size changes can, with some words at some size, change it back and forth. The calls are deferred, and the engine
## runs deferred calls until none is left: such a pair never ends, fills the message queue and takes the game down.
##
##     if LayoutGuard.may(self, &"fit"): _fit.call_deferred()
##
## False once `key` has been asked for more than MOST times in one frame for `o`; the next frame counts anew.

const MOST := 8


static func may(o: Object, key: StringName) -> bool:
	var meta := StringName("guard_" + String(key))
	var now := Engine.get_process_frames()
	var rec: Array = o.get_meta(meta, [-1, 0])
	var n := int(rec[1]) + 1 if int(rec[0]) == now else 1
	o.set_meta(meta, [now, n])
	return n <= MOST

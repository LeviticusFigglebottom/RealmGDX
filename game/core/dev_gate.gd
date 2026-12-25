extends RefCounted
## One switch for developer-only surfaces (UI spec S01, slice plan Q8): the title's Realm Tools window, the
## in-world dev console (`dev_console` action), and the valley's `--dev-shortcuts` keys.
##
## They exist only in a debug build (the editor, `--export-debug`). A release export (`template_release`) has
## `OS.is_debug_build() == false`, so none of them is built or reachable there.
##
## Tests can force the switch to prove the release path without a release export:
##   DevGate.force_for_tests(DevGate.FORCE_OFF) ... DevGate.force_for_tests(DevGate.FORCE_NONE)

const FORCE_NONE := -1
const FORCE_OFF := 0
const FORCE_ON := 1

static var _forced: int = FORCE_NONE


static func dev_tools_enabled() -> bool:
	if _forced != FORCE_NONE:
		return _forced == FORCE_ON
	return OS.is_debug_build()


static func force_for_tests(mode: int) -> void:
	_forced = mode if mode in [FORCE_OFF, FORCE_ON] else FORCE_NONE


static func forced_mode() -> int:
	return _forced

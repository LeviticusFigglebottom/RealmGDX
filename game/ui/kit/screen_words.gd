extends RefCounted
## Player-facing words for the screens that predate the G-35 panel models (the M7 screens, the atlas compass, the
## co-op lobby, the hamlet and dungeon station panels): every header, badge and footer they show reads from the
## string table (game/ui/strings/en_ui.json, keys `screen.*`) instead of printing internal handles such as
## "SLOT %d" or simulation class names. Players are named by seat ("Player 1"), never by slot index.
## Stateless; preload it, no class_name; no player singletons.


static func w(key: String, params: Dictionary = {}) -> String:
	return UiPanelModel.shared_strings().tr_key(key, params)


static func wp(key: String, count: int, params: Dictionary = {}) -> String:
	return UiPanelModel.shared_strings().tr_plural(key, count, params)


## "Player 1" for slot 0: the seat a player sees, counted from one.
static func seat(slot: int) -> String:
	return w("screen.common.player_seat", {"n": maxi(0, slot) + 1})

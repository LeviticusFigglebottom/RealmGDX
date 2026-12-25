extends RefCounted
## The text size the player set (Settings, accessibility.text_size), asked from any node of a place: the valley's and
## the hamlet's HUD orchestrator hold it, the Vault its prefs, the inn both. Pieces that belong to no orchestrator (the
## hamlet's, the inn's and the Vault's cards, their HUD, the travel folio) ask here, so no place falls back to 1.0.
##
##   const PlayerText := preload("res://ui/kit/player_text.gd")
##   card.text_scale = PlayerText.of(self)

const HUDS: Array[StringName] = [&"hud_orchestrator", &"world_hud"]
const STORES: Array[StringName] = [&"prefs_store", &"vault_prefs"]


## The scale for the player of the nearest place at or above `from` (its own slot); `fallback` where nothing knows it.
static func of(from: Node, fallback := 1.0) -> float:
	var n := from
	while n != null:
		var s := at(n, -1.0)
		if s > 0.0:
			return s
		n = n.get_parent()
	return fallback


## The same asked of one object (a place's root), without climbing.
static func at(place: Object, fallback := 1.0) -> float:
	if place == null or not is_instance_valid(place):
		return fallback
	for p: StringName in HUDS:
		var h: Variant = place.get(p)
		if h is Object and is_instance_valid(h) and (h as Object).get(&"text_scale") != null:
			return clampf(float((h as Object).get(&"text_scale")), 0.85, 1.75)
	for p: StringName in STORES:
		var st: Variant = place.get(p)
		if st is ClientPrefsStore:
			var slot: Variant = place.get(&"local_slot")
			return clampf(float((st as ClientPrefsStore).get_pref(int(slot) if slot != null else 0, "accessibility.text_size")), 0.85, 1.75)
	return fallback

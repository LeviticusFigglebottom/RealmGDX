class_name SettledLine
extends RefCounted
## The line a player reads for as long as he rests, has yielded or sits on the ground, with the key that ends it (playtest 3, A9: each
## of these took his legs, and nothing told him). The inn, the valley and the vaults show it in their prompt's place.

const ScreenWords := preload("res://ui/kit/screen_words.gd")


## [action whose key ends it, words], or [] while he is free. `resting`: the room's rest runs.
static func of(actor: Object, resting := false) -> Array:
	if resting:
		return [&"move_forward", ScreenWords.w("hud.settled.resting")]
	if actor == null or not is_instance_valid(actor) or bool(actor.call(&"is_down")):
		return []
	if bool(actor.get(&"yielded")):
		return [&"move_forward", ScreenWords.w("hud.settled.yielded")]
	if StringName(actor.get(&"sitting")) == &"sit_ground":
		return [&"sit", ScreenWords.w("hud.settled.sitting")]
	return []


## The same for a HUD whose prompt is one line of text with a marker: "[@sit] Get up".
static func text(actor: Object) -> String:
	var l := of(actor)
	return "" if l.is_empty() else "[@%s] %s" % [l[0], l[1]]

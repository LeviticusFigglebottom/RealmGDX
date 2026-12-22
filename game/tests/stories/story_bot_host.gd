extends Node
## Cloud MQ: a stand-in for the walked valley that the story bots hand to ValleyStories.apply_effects (the same calls
## on the same session; no scene, no body, no fight). Not a test: preload it, never --script it.

var session: Object = null
var local_slot := 0
var combat_encounters: Object = null

extends RefCounted
## The inn's quirk tells as prose, never as stage directions: the owner read "(Mags: stare)" as a script note, so a cue
## id is a sentence, "Mags watches you.". Barks are BarkLabel.spoken / BarkLabel.told. Static helpers, no state, no RNG.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
## Quirk tell cues (people/data/quirks.json "tell.cue") as what the player sees the person do.
const TELL_PROSE := {  # l10n: ok (the cues SaidGestures plays by)
	"count_coins": "counts coins under the table",
	"dice_rattle": "rattles dice in a cup",
	"fiddle": "fiddles with something in a pocket",
	"flinch": "flinches at a sudden noise",
	"glance_round": "glances round the room",
	"grip_hilt": "rests a hand on a sword hilt",
	"hum": "hums a little tune",
	"nibble": "nibbles at a heel of bread",
	"preen": "smooths their hair",
	"rhyme": "mutters a rhyme under their breath",
	"sing": "sings softly under their breath",
	"sip": "sips from a cup",
	"spit": "spits into the rushes",
	"stare": "watches you",
	"whistle": "whistles softly",
	"whittle": "whittles at a stick of pine",
}


## "Mags watches you." for a tell cue; an unknown cue reads as its words.
static func tell_prose(speaker: String, cue: String) -> String:
	var act := String(TELL_PROSE.get(cue, cue.replace("_", " ").strip_edges()))
	return sentence(speaker, act)


## "<speaker> <act>." with the act's first letter lower-cased (gestures are written "*Hums a tune*" too).
static func sentence(speaker: String, act: String) -> String:
	var a := act.strip_edges().trim_suffix(".").strip_edges()
	if a == "":
		return ""
	if a.length() > 1 and a[0] == a[0].to_upper() and a[1] == a[1].to_lower():
		a = a[0].to_lower() + a.substr(1)
	var who := speaker.strip_edges()
	return ("%s %s." % [who, a]) if who != "" else (a[0].to_upper() + a.substr(1) + ".")

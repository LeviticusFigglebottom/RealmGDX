extends RefCounted
## Lane scenes: the inn's ambient gestures as prose, never as stage directions. The owner read "(Mags: stare)",
## "Wendel: Fidgets" and a floating "Fidgets" as script notes. Now:
## - a quirk tell (a cue id) is a sentence: "Mags watches you.";
## - a bark that is only a gesture ("*fidgets*") is a sentence in the log ("Wendel fidgets.") and is not floated;
## - a gesture inside spoken words ("Truly, truly, *fidgets* Mind...") is left out: only the words are shown.
## Static helpers, no state, no RNG.

## Quirk tell cues (people/data/quirks.json "tell.cue") as what the player sees the person do.
const TELL_PROSE := {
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


## True when the whole bark is one gesture ("*fidgets*").
static func is_gesture(txt: String) -> bool:
	var t := txt.strip_edges()
	return t.length() > 2 and t.begins_with("*") and t.ends_with("*") and t.count("*") == 2


## The spoken words only: gestures between asterisks are left out, and the punctuation around them tidied.
## "" when nothing is said.
static func spoken(txt: String) -> String:
	var t := txt.strip_edges()
	if not t.contains("*"):
		return t
	var re := RegEx.new()
	re.compile("\\s*[*][^*]*[*]\\s*")
	t = re.sub(t, " ", true).replace("*", "")
	var tidy := RegEx.new()
	tidy.compile("\\s+([,.;:!?])")
	t = tidy.sub(t, "$1", true)
	tidy.compile("([,;:])(?:\\s*[,;:])+")
	t = tidy.sub(t, "$1", true)
	tidy.compile("\\s{2,}")
	t = tidy.sub(t, " ", true).strip_edges()
	t = t.trim_prefix(",").trim_prefix(";").strip_edges()
	if t.ends_with(",") or t.ends_with(";") or t.ends_with(":"):
		t = t.substr(0, t.length() - 1) + "."
	if t != "" and t.length() > 1 and t[0] == t[0].to_lower():
		t = t[0].to_upper() + t.substr(1)
	return t


## One bark as the log shows it: [line, speaker for the pill ("" when the line already names them)].
static func bark_line(speaker: String, txt: String) -> Array:
	if is_gesture(txt):
		return [sentence(speaker, txt.strip_edges().substr(1, txt.strip_edges().length() - 2)), ""]
	var s := spoken(txt)
	if s == "":
		return ["", ""]
	return [s, speaker]


## A finished caption "Name: body" whose body may carry gestures.
static func caption_line(text: String) -> String:
	var i := text.find(": ")
	if i <= 0 or i > 40:
		var s := spoken(text)
		return s if s != "" else text.replace("*", "")
	var who := text.substr(0, i)
	var r := bark_line(who, text.substr(i + 2))
	if String(r[0]) == "":
		return ""
	return ("%s: %s" % [r[1], r[0]]) if String(r[1]) != "" else String(r[0])

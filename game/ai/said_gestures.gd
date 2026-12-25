class_name SaidGestures
extends RefCounted
## What a line says its speaker does ("*whittles*", "*takes a swig from a flask*"), and what the body does meanwhile. The
## words are written in data/themes/<theme>/dialogue; the habits are IdleManners.SAID. Every gesture there has a row here
## (test_said_gestures): a habit, "still" (too small to see, or nothing of the kind is near: he stands quietly, and no habit
## of his own comes in between), or "sound" (heard, not seen: his body goes on as it likes).
## A line whose gesture the body cannot do now, because it sits, works or carries, is not said: fit() takes another or waits.

const NONE := &""
const STILL := &"still"
const SOUND := &"sound"
## A gesture that names a thing ("{quirk.arg}") is written up to the name.
const TABLE := {
	"hums a little tune": SOUND, "hm-hm-hmmm": SOUND, "hums tunelessly": SOUND, "hums the same three notes as always": SOUND,
	"sings": SOUND, "sings under their breath": SOUND, "warbles": SOUND, "whistles": SOUND, "whistles a jig": SOUND,
	"whistles through a gap in their teeth": SOUND, "whistles a jolly tune": SOUND, "rhymes something under their breath": SOUND,
	"hic": SOUND, "wheeze": SOUND, "urp": SOUND, "sigh": SOUND, "tink, tink, tink": SOUND, "smells faintly of ale, and also strongly of ale": SOUND,
	"whittles": &"whittle", "shaves a curl of wood off a little carved fox": &"whittle", "carves a tiny face into a stick": &"whittle",
	"whittles a spoon that will never be finished": &"whittle",
	"takes a swig from a flask": &"drink", "shuffles a greasy deck of cards": &"cards", "lights another candle": &"candle",
	"munches on ": &"munch",
	"counts on their fingers": &"count", "fidgets": &"fiddle", "fiddles with something": &"fiddle", "twitches": &"fiddle",
	"rattles dice in a pocket": &"pocket", "pockets something shiny": &"pocket", "pats a bulging pouch of ": &"pocket",
	"glances at the shadows": &"glance", "keeps an eye out for ": &"glance", "glances at the temple and away": &"glance",
	"glances down the lane at someone": &"glance", "looks over a shoulder": &"glance",
	"shudders": &"shudder", "shivers at the sound of the river": &"shudder", "flinches at the hearth": &"shudder",
	"adjusts their hair": &"hair", "preens": &"hair", "touches a cord on their wrist - the oath": &"wrist",
	"sniffs": &"sniff", "smells the air for smoke": &"sniff", "spits": &"spit", "peers at your gear": &"peer",
	"does the thing they always do": STILL, "counts your buttons under their breath": STILL, "edges away from the trough": STILL,
	"smiles dreamily": STILL, "makes a small odd sign with two fingers, then hides it": STILL, "blushes for no reason": STILL,
	"checks their reflection in a puddle": STILL,
}
## The cues of a quirk's `tell` (game/people/data/quirks.json), which the inn writes as a sentence (InnCaptions.TELL_PROSE).
const TELLS := {
	"hum": SOUND, "sing": SOUND, "rhyme": SOUND, "whistle": SOUND, "count_coins": &"coins", "dice_rattle": &"dice", "fiddle": &"pocket",
	"flinch": &"shudder", "glance_round": &"glance", "grip_hilt": &"hilt", "nibble": &"munch", "preen": &"hair", "sip": &"sip",
	"spit": &"spit", "stare": STILL, "whittle": &"whittle",
}
## What a body at an inn table does by itself (RigAnimator.action) that is the cue already.
const SEATED := {&"sip": &"drink", &"dice": &"dice"}
const AT_THE_MOUTH := [&"drink", &"munch", &"sip"]


## The words between the first two asterisks, "" when there are none.
static func words(text: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = words_q24(text)
	ValleyLife.QE("said_gestures.words", _qt)
	return _qr


static func words_q24(text: String) -> String:
	var a := text.find("*")
	var b := text.find("*", a + 1) if a >= 0 else -1
	return text.substr(a + 1, b - a - 1).strip_edges() if b > a + 1 else ""


## The gesture of a line: a habit, STILL, SOUND, or NONE. One no row knows is taken for STILL.
static func of(text: String) -> StringName:
	var _qt := ValleyLife.QB()
	var _qr: StringName = of_q24(text)
	ValleyLife.QE("said_gestures.of", _qt)
	return _qr


static func of_q24(text: String) -> StringName:
	var w := words(text).to_lower()
	if w == "":
		return NONE
	if TABLE.has(w):
		return TABLE[w]
	for k: String in TABLE:
		if k.ends_with(" ") and w.begins_with(k):
			return TABLE[k]
	return STILL


static func known(text: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = known_q24(text)
	ValleyLife.QE("said_gestures.known", _qt)
	return _qr


static func known_q24(text: String) -> bool:
	var w := words(text).to_lower()
	return w == "" or TABLE.has(w) or TABLE.keys().any(func(k: String) -> bool: return k.ends_with(" ") and w.begins_with(k))


## Whether this body can do what the line says, now: it stands, and its hands are empty. A body nobody sees can do anything.
static func can(rig: VoxelRig, text: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = can_q24(rig, text)
	ValleyLife.QE("said_gestures.can", _qt)
	return _qr


static func can_q24(rig: VoxelRig, text: String) -> bool:
	if of(text) in [NONE, SOUND] or not is_instance_valid(rig):
		return true
	var hips := rig.bones.get(&"hips") as Node3D
	if hips != null and hips.position.y < (rig.rest[&"hips"] as Vector3).y * 0.8:
		return false
	if of(text) in AT_THE_MOUTH and teeth_full(rig):
		return false
	return rig.hand_free(&"weapon_r") and rig.hand_free(&"weapon_l")


## A pipe or a straw between the teeth: nobody drinks or eats round it. (One lost in a beard is not drawn: FigureGear.)
static func teeth_full(rig: VoxelRig) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = teeth_full_q24(rig)
	ValleyLife.QE("said_gestures.teeth_full", _qt)
	return _qr


static func teeth_full_q24(rig: VoxelRig) -> bool:
	var look := rig.desc.get("look") as NpcLook
	if look == null or String(look.feature(&"beard", &"")) in ["short", "full", "long", "forked"]:
		return false
	return (look.acc(&"face_items", []) as Array).any(func(i: Variant) -> bool: return String(i) in ["pipe", "straw"])


## `habit` with what an inn regular is at: "yes", "no" (its hands have work, or it is up and about), or "is" when it does so already.
static func at_table(habit: StringName, actor: RigActor) -> StringName:
	var _qt := ValleyLife.QB()
	var _qr: StringName = at_table_q24(habit, actor)
	ValleyLife.QE("said_gestures.at_table", _qt)
	return _qr


static func at_table_q24(habit: StringName, actor: RigActor) -> StringName:
	if habit in [NONE, SOUND]:
		return &"yes"
	var act: StringName = actor.anim.action if actor.anim != null else &""
	if SEATED.get(habit, &"-") == act:
		return &"is"
	if actor.is_down() or actor.get(&"mode") in [&"walk", &"fight", &"flee", &"fire", &"away"] or act in [&"strum", &"sleep", &"wipe"]:
		return &"no"
	if habit in AT_THE_MOUTH and teeth_full(actor.rig):
		return &"no"
	return &"yes" if actor.rig.hand_free(&"weapon_r") and actor.rig.hand_free(&"weapon_l") else &"no"


## The line without its gesture.
static func bare(text: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = bare_q24(text)
	ValleyLife.QE("said_gestures.bare", _qt)
	return _qr


static func bare_q24(text: String) -> String:
	var a := text.find("*")
	var b := text.find("*", a + 1) if a >= 0 else -1
	return (text.left(a).strip_edges() + " " + text.substr(b + 1).strip_edges()).strip_edges() if b > a else text


## `lines` of `npc` as this body can say them: a gesture it cannot do now is left out of its line; a line that was nothing
## else asks `other` (Callable() -> String) for another, and waits for a better time (is left out) when there is none.
static func fit(lines: Array, npc: int, rig: VoxelRig, other := Callable()) -> void:
	var _qt := ValleyLife.QB()
	fit_q24(lines, npc, rig, other)
	ValleyLife.QE("said_gestures.fit", _qt)


static func fit_q24(lines: Array, npc: int, rig: VoxelRig, other := Callable()) -> void:
	for i in range(lines.size() - 1, -1, -1):
		var l: Dictionary = lines[i]
		var text := String(l.get("text", ""))
		if int(l.get("who", 0)) != npc or can(rig, text):
			continue
		var rest := bare(text)
		if rest == "" and other.is_valid():
			rest = String(other.call())
		if rest != "":
			l["text"] = rest
		elif lines.size() > 1:
			lines.remove_at(i)

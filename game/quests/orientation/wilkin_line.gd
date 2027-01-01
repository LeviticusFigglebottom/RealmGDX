class_name WilkinLine
extends RefCounted
## The first line, "Wilkin's Wagon": what of it is done, and where it stands. Marta's nephew went for lamp oil and salt and is
## days late; his wagon is at the Watchtower Crag, he himself is shut in under Hollowbone.
## Rules only: no scene, no session. OrientationLine keeps the facts per slot and saves them, ValleyOrientation feeds them from
## the valley, the talks are data (data/quests/talks/wilkin_*.json). A fact is a name with a whole number; it is set once and not taken back. Where the line
## stands is read from the facts each time, never stored: whoever finds the wagon first is as far as whoever was sent to it.
## Every word is in the string table under "quest.wilkin.".

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const ENTRY_BED := "bed"                 # the journal's first entry: a bed for the night. Closed when he has had it, or has another worry
const ENTRY := "wilkin"
const ENTRY_HOWE := "howe"               # what comes of it, where the journey has that place

## The facts, in the order a player is most likely to come by them.
const FACTS: Array[String] = [
	"at_flagon",      # he stood at her door
	"spoke",          # Marta has spoken with him
	"heard",          # he knows who Wilkin is
	"yes",            # he said that he would look for him
	"no",             # 1: he said that it is not his business, 2: he let it go in the journal
	"aldric",         # Ser Aldric has told him of the crag
	"near",           # he went to the crag without asking him first
	"lesson",         # 1: block, 2: and out from under, 3: and the blow back; the whole of what he teaches for the axe
	"maud",           # Maud Harrow has told him of the wagon
	"lent",           # 1: Bramble is on loan until the boy is home, 2: he would sooner walk
	"gorm",           # Gorm Ironhand is dead
	"crag",           # all three are
	"tally",          # Gorm's tally is read: the boy is under Hollowbone
	"met",            # he has spoken with Wilkin through the door
	"sent",           # Wilkin is running home
	"sergeant",       # nobody went in time: the sergeant fetched him
	"home",           # it is told at the Flagon: the line is done
	"howe",           # 1: he will look at the Lamplit Howe, 2: let it lie
	"pours",          # 1: Wilkin will pour for the man who bought the oil, 2: he will not
	"watch",          # he has seen Marta watch the door: he slept in her house before he had answered her, or his journey is from before Wilkin
	"marta_gone",     # Marta is dead. 1: he killed her, and it is known, 2: otherwise
	"hurt_told",      # somebody has told him to have his wounds seen to before he goes on
	"last_seen_day",  # the day Marta last asked after the boy
]

## Facts that count up; facts he may still change his mind about; facts that may come after the end; facts that are the end.
const GROWS: Array[String] = ["lesson", "last_seen_day"]
const CHOICES: Array[String] = ["yes", "no", "lent", "howe", "pours"]
const AFTER: Array[String] = ["howe", "pours"]
const ENDS: Array[String] = ["home", "sergeant"]

## The steps, by the aim each has ("quest.wilkin.aim.<step>").
const STEPS: Array[String] = ["flagon", "ask", "aldric", "crag", "wagon", "barrow", "clear", "home"]   # theme-lint: ok (ids of the line's steps)
const PLACE := {"flagon": "flagon", "ask": "flagon", "aldric": "yard", "crag": "crag", "wagon": "crag", "barrow": "barrow", "clear": "barrow", "home": "flagon"}   # theme-lint: ok (ids of the line's steps)
## The steps that want Marta alive and awake to him (TownDead.needs).
const EVENING: Array[String] = ["flagon", "ask"]

const DAYS := 7                          # so many days after he hears of it, or finds the wagon, the sergeant goes himself ...
const NOON := 12 * 60                    # ... at noon
const LATE_FROM := 17 * 60               # from here on she sends nobody to the crag, and Ser Aldric can wait for the morning
const LATE_UNTIL := 6 * 60


static func has(f: Dictionary, k: String) -> bool:
	return int(f.get(k, 0)) > 0


## Is he up out of the barrow, by whoever's doing?
static func is_up(f: Dictionary) -> bool:
	return has(f, "sent") or has(f, "sergeant") or has(f, "home")


## Has the line begun for him: he has heard of the boy, or found the wagon, or the boy himself?
static func begun(f: Dictionary) -> bool:
	return has(f, "heard") or has(f, "tally") or has(f, "met")


static func over(f: Dictionary) -> bool:
	return has(f, "home") or has(f, "sergeant")


## Is it his to see to? He said yes, or he has gone so far that nobody had to ask him.
static func taken_up(f: Dictionary) -> bool:
	return not over(f) and not has(f, "no") and (has(f, "yes") or has(f, "tally") or has(f, "met"))


## Where the line stands. "" once it is over, or when he wants none of it. `no_aldric`: Ser Aldric is dead, and nobody is sent
## to him.
static func step_of(f: Dictionary, no_aldric := false) -> String:
	if over(f) or has(f, "no"):
		return ""
	if has(f, "sent"):
		return "home"
	if has(f, "met"):
		return "clear"
	if has(f, "tally"):
		return "barrow"   # theme-lint: ok (ids of the line's steps)
	if has(f, "gorm") or has(f, "crag"):
		return "wagon"   # theme-lint: ok (ids of the line's steps)
	if has(f, "yes"):
		return "crag" if has(f, "aldric") or has(f, "near") or no_aldric else "aldric"
	if has(f, "spoke") or has(f, "watch"):
		return "ask"
	return "flagon"


static func is_late(minute_of_day: int) -> bool:
	var m := posmod(minute_of_day, 1440)
	return m >= LATE_FROM or m < LATE_UNTIL


## The key of the aim's words (`words`) at step `step`, at this hour.
static func aim_key(f: Dictionary, step: String, minute_of_day: int) -> String:
	if step == "":
		return ""
	if step == "aldric" and is_late(minute_of_day):
		return "aim.aldric_night"
	if step == "flagon" and not is_late(minute_of_day) and posmod(minute_of_day, 1440) < NOON:
		return "aim.flagon_day"              # nobody looks for a bed at breakfast
	if step == "ask" and has(f, "heard"):
		return "aim.answer"
	return "aim." + step


## The last day of the boy's week, from the day (whole number) he heard or found it.
static func term_day(began_tick: int) -> int:
	return floori(began_tick / 1440.0) + DAYS


## Has the sergeant gone by minute `now`? `on_his_way`: he stands on the crag or in Hollowbone at this moment. Nobody is told
## that he came too late while he is coming: the sergeant waits until he is out again.
static func sergeant_goes(f: Dictionary, began_tick: int, now: int, on_his_way: bool) -> bool:
	if over(f) or has(f, "sent") or not begun(f) or began_tick < 0 or on_his_way:
		return false
	return now >= term_day(began_tick) * 1440 + NOON


## What a fact brings into the journal, "" for nothing: the key of its paragraph.
static func paragraph(f: Dictionary, fact: String) -> String:
	match fact:
		"watch":
			return "asked" if has(f, "heard") else "old"
		"yes":
			return "" if has(f, "tally") or has(f, "met") else "yes"
		"no":
			return ("let_go" if int(f["no"]) == 2 else "no") if has(f, "heard") or has(f, "tally") or has(f, "met") else ""
		"aldric":
			return "aldric" if has(f, "yes") and not has(f, "tally") else ""
		"gorm", "crag":
			if has(f, "tally"):
				return ""
			if has(f, "no"):
				return "gorm_no"                         # he wanted none of it, and has come there all the same
			return "gorm" if has(f, "heard") else "gorm_first"      # (who Gorm was, and whose wagon: nobody has told him)
		"tally":
			return "tally" if has(f, "heard") else "tally_first"
		"met":
			return "" if has(f, "tally") else "met_first"
		"sent", "home", "sergeant":
			if fact == "sergeant" and not has(f, "yes") and not has(f, "tally") and not has(f, "met"):
				return ""                                # he had never said that he would
			return fact
	return ""


## Which of the older road's steps a journey stood at, and what it is as far as Wilkin goes. Index into the eight steps of
## "The Road In" (arrival, welcome, rest, errand, yard, road, stable, barrow).
static func from_the_road(i: int, walked := true) -> Dictionary:
	if i <= 0:
		return {}
	if i == 1:
		return {"at_flagon": 1}
	if i <= 5:
		return {"at_flagon": 1, "watch": 1}
	return {"at_flagon": 1, "watch": 1, "gorm": 1, "crag": 1} if walked else {"at_flagon": 1, "watch": 1}


static func words(key: String, params := {}) -> String:
	return ScreenWords.w("quest.wilkin." + key, params)

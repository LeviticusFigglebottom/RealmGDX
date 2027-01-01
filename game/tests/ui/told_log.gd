extends RefCounted
## What a player was told, by whichever way it came (cloud T): every line of text that came up on the screen, with the surface it stood on
## and when. It reads the screen itself and no system's own list, so a notice somebody adds tomorrow is in it too.
## For tests that ask how often one event was told (test_told_once.gd):
##   var log := ToldLog.new(valley)      (then look() once a frame)
##   log.mark()                          from here on
##   log.of(["Hrodric"])                 the tellings since the mark that name all of these: [{surface, text, at, till}]

## What only says how things stand: it may name the event for as long as it is so. Everything else that comes up is a telling.
const STANDING: Array[String] = ["GoalLine", "GoalSign", "CompassRibbon", "CalendarHud", "VitalsCluster", "WeaponStrip", "ProximityPrompt", "Condition",
	"LockOnMarker", "CombatSides", "WindMark", "PerfTelemetryHud", "CalendarSeasonHudHost", "AstronomyCartographyPill"]
## Names a player would give them. What is not here is listed under its own node's name.
const SURFACES := {"ActionFeedbackBanner": "notice line", "LocationArrivalBanner": "place banner", "CombatTargetBar": "foe's bar", "SaidOver": "over a head",
	"ToastStack": "notice card", "ArrivalDigestBanner": "news on arrival", "TaskCard": "task card", "InteractionCard": "card"}
## A line that is gone for less than this and comes back is the same telling (a page was opened over it).
const SAME_S := 1.0

var rows: Array[Dictionary] = []
var clock := 0.0
var _valley: Node = null
var _since := 0


func _init(valley: Node) -> void:
	_valley = valley


func mark() -> void:
	_since = rows.size()
	for r: Dictionary in rows:
		r["old"] = true


## Once a frame. `dt`: the time since the last look.
func look(dt: float) -> void:
	clock += dt
	if _valley != null and is_instance_valid(_valley):
		_walk(_valley, "", 0)


func _walk(n: Node, surface: String, depth: int) -> void:
	if n is Window and not (n as Window).visible or n is CanvasLayer and not (n as CanvasLayer).visible:
		return
	if n is Node3D and not (n is CanvasItem) and n != _valley:
		return                                   # (the world: its signs and letters are no notices)
	if n is CanvasItem and (not (n as CanvasItem).visible or (n as CanvasItem).modulate.a < 0.05):
		return
	var nm := String(n.name)
	if STANDING.has(nm) or nm == "CaptionStrip":  # (captions are sounds: a second clap of thunder is a second sound, not the same news again)
		return
	var here := surface
	if n is DialoguePanel:
		here = "talk"
	elif nm.begins_with("SaidOver"):
		here = "over a head"
	elif SURFACES.has(nm):
		here = String(SURFACES[nm])
	elif here == "" and n is Control and not nm in ["HudRoot", "HudFrame", "NoticeToastBar"] and not nm.begins_with("Region_") and not nm.begins_with("@"):
		here = nm
	if here != "":
		if n is Label:
			_saw(here, (n as Label).text)
		elif n is RichTextLabel:
			_saw(here, (n as RichTextLabel).get_parsed_text())
	for c: Node in n.get_children():
		_walk(c, here if here != "HudWindows" else "", depth + 1)


func _saw(surface: String, text: String) -> void:
	for line: String in text.split("\n"):
		var t := line.strip_edges()
		if t == "":
			continue
		var i := rows.size() - 1
		while i >= 0 and not (rows[i]["surface"] == surface and rows[i]["text"] == t):
			i -= 1
		if i >= 0 and clock - float(rows[i]["till"]) <= SAME_S:
			rows[i]["till"] = clock
			continue
		rows.append({"surface": surface, "text": t, "at": clock, "till": clock})


## The tellings since the mark that name every one of `names` (each may be "one|or the other"; capitals do not count). What one surface
## shows at the same moment is one telling: a card with its title and its words.
func of(names: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(_since, rows.size()):
		var r: Dictionary = rows[i]
		var low := String(r["text"]).to_lower()
		if not names.all(func(one: String) -> bool: return Array(one.to_lower().split("|")).any(func(w: String) -> bool: return low.contains(w))):
			continue
		if out.any(func(o: Dictionary) -> bool: return o["surface"] == r["surface"] and r["surface"] in ["task card", "card", "talk"] and absf(float(o["at"]) - float(r["at"])) < 0.5):
			continue
		out.append(r)
	return out


## The pairs of tellings since the mark that say the same in nearly the same words, whatever they speak of: [[a, b]].
func echoes(share := 0.6) -> Array:
	var out: Array = []
	for i in range(_since, rows.size()):
		for k in range(i + 1, rows.size()):
			if same_words(String(rows[i]["text"]), String(rows[k]["text"])) >= share and not (rows[i]["surface"] == rows[k]["surface"] and rows[i]["text"] != rows[k]["text"] and rows[i]["surface"] == "foe's bar"):
				out.append([rows[i], rows[k]])
	return out


## Which share of the shorter line's weighty words (four letters and more) stands in the other; 0 under three such words.
static func same_words(a: String, b: String) -> float:
	var wa := _words(a)
	var wb := _words(b)
	var few := wa if wa.size() <= wb.size() else wb
	var many := wb if wa.size() <= wb.size() else wa
	if few.size() < 3:
		return 0.0
	return float(few.keys().filter(func(w: String) -> bool: return many.has(w)).size()) / float(few.size())


static func _words(t: String) -> Dictionary:
	var out := {}
	var w := ""
	for c: String in (t.to_lower() + " ").split(""):
		if c != c.to_upper():
			w += c
		elif c != "'" and c != "’":
			if w.length() >= 4:
				out[w] = true
			w = ""
	return out


func told(list: Array) -> String:
	return "; ".join(PackedStringArray(list.map(func(r: Dictionary) -> String: return "%.1f s %s: \"%s\"" % [r["at"], r["surface"], String(r["text"]).left(160)])))

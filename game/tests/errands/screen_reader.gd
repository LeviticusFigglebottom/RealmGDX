extends RefCounted
## How somebody who knows only the screen reads it: which row of a talk or a card has to do with what the goal line asks, and whether
## the hour the line names is now. Used by tests/errands/screen_errand.gd and by the fun gauge's goal player (tests/gauges/fun_play.gd).

const WAY_OUT := ["leave", "close", "cancel", "farewell", "back", "later", "no", "not_now", "refuse", "decline", "topic:menu"]
const CRIMES := ["steal", "lift", "pick", "rob", "raid", "resist", "bribe", "threaten", "burn", "attack", "kill"]
const NOT_THIS := ["accept", "laws", "abroad", "act", "tutor", "rumours", "sell"]      # another matter than the one in hand, whatever words they share
const STOP := ["with", "that", "this", "them", "they", "then", "what", "from", "your", "have", "will", "here", "there", "about", "into", "before", "after", "speak", "tell", "told", "want", "take", "bring", "goes", "says", "said", "town", "ask", "asks", "when", "where", "whom", "until", "more", "some", "over", "only", "first", "please", "their", "would", "could", "goodbye", "night"]


## The words that carry something, by their first five letters.
static func stems(t: String) -> Array[String]:
	var out: Array[String] = []
	for m: RegExMatch in RegEx.create_from_string("[A-Za-z]{4,}").search_all(t):
		var w := m.get_string().to_lower()
		if not (w in STOP) and not out.has(w.left(5)):
			out.append(w.left(5))
	return out


static func shared(a: String, b: String) -> int:
	var sb := stems(b)
	return stems(a).filter(func(w: String) -> bool: return sb.has(w)).size()


## The row of `rows` ([id, words, ...]) that has most to do with `about`; one pressed before (`times`: id -> how often, under this same
## line) counts less. [row, score]; [[], 0] when only ways out are left.
static func choose(rows: Array, about: String, times: Dictionary) -> Array:
	var best: Array = []
	var score := 0
	for r: Array in rows:
		var id := String(r[0])
		if WAY_OUT.any(func(w: String) -> bool: return id == w or id.begins_with(w + ":") or id.begins_with(w + "_")) \
				or CRIMES.any(func(w: String) -> bool: return id.contains(w)) or id.get_slice(":", 0) in NOT_THIS:
			continue
		var n := shared(String(r[1]), about) * 2 - int(times.get(id, 0)) * 3
		if best.is_empty() or n > score:
			best = r
			score = n
	return [best, score]


## Does the line say that now is not the hour?
static func now_fits(g: String, h: float) -> bool:
	if g.contains(", tomorrow") or g.contains("Try again") or g.contains("is asleep") or RegEx.create_from_string("in \\d+ (days|sleeps)").search(g) != null \
			or RegEx.create_from_string("(?:Up by|again from) (\\d+) o'clock").search(g) != null:
		return false
	if g.contains("day or night"):
		return true
	for sp: Variant in StoryEngine.hours_spans().values():
		if sp is Dictionary and g.contains(String((sp as Dictionary)["when"])):
			var a := float(sp["from"])
			var b := float(sp["to"])
			return (h >= a and h < b) if a <= b else (h >= a or h < b)
	for n: int in [7, 8, 12, 18, 19]:
		var w := HamletBook.word("clock_%d" % n)
		if n >= 12 and g.contains(HamletBook.word("goal_till", {"to": w})):
			return h < n
		if n < 12 and g.contains(HamletBook.word("goal_from", {"from": w})):
			return h >= n and h < 18.0
	return not (g.contains("by day") or g.contains("in the morning")) or (h >= 8.0 and h < 18.0)

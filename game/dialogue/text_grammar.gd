class_name TextGrammar
extends RefCounted
## The `realm-grammar/1` realiser (DIALOGUE.md §3–4, data/dialogue/context.json): Tracery-like symbols with
## `when` predicates, voice-weighted fragment choice (voice.json: trait poles, mood, opinion, role, place, knobs,
## dialogue.variety), lexicon rendering of tokens, modifiers, bindings, optional clauses, and post-expansion
## transforms (hedges, oaths, the liar's tell, slurring, address, quirk tics).
##
## Pure presentation: it reads a context Dictionary (built by dialogue_context.gd from read-only views) and a
## LocalRng seed; it never touches sim state. Unknown paths in `when` evaluate false; a fragment whose text needs a
## missing value is skipped in favour of another (never crashes, never prints "{fact.victim}").

const R := preload("res://people/people_rng.gd")
const D := preload("res://people/people_data.gd")

const MODS := ["cap", "capall", "a", "s", "pos", "lower", "ed"]
const FORMS := ["noun", "plural", "adj", "verb_past", "verb_ing", "title", "address"]
const POLES := ["bold", "timid", "kind", "cruel", "honest", "deceitful", "greedy", "generous", "pious", "profane",
	"ambitious", "content", "loyal", "fickle", "hot", "calm"]
const ENUM_ORDER := {"off": 0, "low": 1, "full": 2, "terse": 0, "normal": 1, "chatty": 2,
	"none": 0, "light": 1, "heavy": 2}
const LEX_CATS := ["roles", "jobs", "deeds", "events", "goods_tags_fallback", "site_roles", "building_roles", "substances",
	"weapon_families", "bonds", "situations", "weather", "seasons", "times", "wealth_tiers", "trait_poles",
	"quirk_args", "dark_bits", "governments"]
const NAME_PATHS := [
	"speaker.name", "speaker.first", "speaker.kin_name", "speaker.secret_target",
	"listener.name",
	"subject.name", "subject.first",
	"fact.agent", "fact.victim", "fact.target", "fact.source", "fact.place", "fact.far_place",
	"place.settlement", "place.ruler", "place.faction", "place.landmark", "place.region",
	"situation.subject", "situation.place", "situation.giver", "situation.rival", "situation.solver",
	"price.dear_place", "politics.enemy", "politics.plotter", "route.landmark",
	"town.settlement", "town.realm", "town.ruler", "town.enemy", "town.loss",
]
const _NON_NAME_FIRST := ["The", "A", "An", "My", "Our", "Your", "His", "Her", "Their", "Some"]
const MAX_DEPTH := 14

var symbols: Dictionary = {}      # name -> Array[Dictionary {t, w, tags, when, once}]
var lexicon: Dictionary = {}
var voice: Dictionary = {}
var quirk_hooks: Dictionary = {}
var _lex_index: Dictionary = {}   # token -> entry (Dictionary of forms or Array of nouns)
var _re_bind := RegEx.new()
var _re_opt := RegEx.new()
var _re_sym := RegEx.new()
var _re_var := RegEx.new()
var missing_log: Array = []       # symbols that were asked for but do not exist (lint/test aid)

static var _shared: Object = null
static var _shared_lock := Mutex.new()      # workers may ask first


## One grammar per theme (the theme files are ~250 KB); `theme` selects data/themes/<theme>/dialogue. With no theme
## given it follows the active theme (ThemeData; B5), else the pack resolver's theme: the grammar is built again only
## when that theme changes, so under the default theme it is the one grammar it always was.
static func shared(theme: String = "") -> Object:
	_shared_lock.lock()
	var got := _shared_locked(theme)
	_shared_lock.unlock()
	return got


static func _shared_locked(theme: String = "") -> Object:
	var want := theme if theme != "" else (ThemeData.active_id() if ThemeData.active_id() != ThemeData.DEFAULT_ID else DataPacks.active_theme())
	if not is_instance_valid(_shared) or String(_shared.get(&"theme_id")) != want:
		_shared = load("res://dialogue/text_grammar.gd").new(want)
	return _shared


var theme_id := ""


func _init(theme: String = "fantasy") -> void:  # theme-lint: ok (the default argument is the default theme's id)
	theme_id = theme
	_re_bind.compile("\\[(\\w+):#([^#]+)#\\]")
	_re_opt.compile("\\(\\?(.*?)\\?\\)")
	_re_sym.compile("#([^#\\s]+)#")
	_re_var.compile("\\{([^}|]+)(?:\\|([^}]+))?\\}")
	voice = D.data("dialogue/voice.json")
	quirk_hooks = D.data("dialogue/quirk_hooks.json")
	# B5 layering: a theme other than the default is read over the default theme's grammar, file by file and
	# symbol by symbol (a theme ships only the symbols it words its own way; its lexicon is merged key by key).
	# Under the default theme this is exactly the one folder it always read.
	if theme != ThemeData.DEFAULT_ID and DirAccess.dir_exists_absolute(D.root().path_join("themes/%s/dialogue" % theme)):
		_load_dialogue_dir(ThemeData.DEFAULT_ID)
	_load_dialogue_dir(theme)
	for cat: String in LEX_CATS:
		var m: Variant = lexicon.get(cat, {})
		if m is Dictionary:
			for tok: String in m:
				_lex_index[tok] = m[tok]


func _load_dialogue_dir(theme: String) -> void:
	var dir := D.root().path_join("themes/%s/dialogue" % theme)
	var appends: Array = []   # ["+symbol" fragments]: added to the symbol of that name once every file is read
	# Folder list and files through the layered resolver (docs/prod/packs/DESIGN.md): a pack can add a grammar
	# file. With nothing layered this is the same listing and the same reads as before.
	for f in DataPacks.files_at(dir):
		if not f.ends_with(".json"):
			continue
		var d: Variant = D.data("themes/%s/dialogue/%s" % [theme, f])
		if not (d is Dictionary):
			continue
		if f == "lexicon.json":
			lexicon = d if lexicon.is_empty() else ThemeData.merge_over(lexicon, d)
			continue
		_add_symbols((d as Dictionary).get("symbols", {}), appends)
	# "+name": fragments another file adds to a symbol it does not own (town.json adds rumour.body lines for the
	# Chronicle's town news), so the owner's file stays as it is.
	for pair: Array in appends:
		var into: Array = symbols.get(String(pair[0]), [])
		into.append_array(pair[1])
		symbols[String(pair[0])] = into


func _add_symbols(syms: Dictionary, appends: Array) -> void:
	for k: String in syms:
		var arr: Array = []
		for fr in syms[k]:
			arr.append(_norm(fr))
		if k.begins_with("+"):
			appends.append([k.substr(1), arr])
		else:
			symbols[k] = arr


static func _norm(fr: Variant) -> Dictionary:
	if fr is String:
		return {"t": fr, "w": 1.0, "tags": [], "when": [], "once": false}
	var d: Dictionary = fr
	return {"t": str(d.get("t", "")), "w": float(d.get("w", 1.0)), "tags": d.get("tags", []), "when": d.get("when", []),
		"once": bool(d.get("once", false))}


var _kinds_named := {}           # symbol -> {kind: true}, read from the conditions of its lines once


## Whether a line of `symbol` is written for this very kind of thing (its condition names `kind`): what has no words of
## its own can only be told as "something happened".
func names_kind(symbol: String, kind: String) -> bool:
	if not _kinds_named.has(symbol):
		var got := {}
		var rx := RegEx.create_from_string("(?:event|deed|situation)\\.[A-Za-z_]+")
		for fr: Dictionary in symbols.get(symbol, []):
			for w: Variant in fr["when"]:
				for m: RegExMatch in rx.search_all(String(w)):
					got[m.get_string()] = true
		_kinds_named[symbol] = got
	return (_kinds_named[symbol] as Dictionary).has(kind)


## Whether the lexicon has a word for this token.
func has_word(token: String) -> bool:
	return _lex_index.has(token)


func has_symbol(name: String) -> bool:
	return symbols.has(name)


## Whether any fragment of `symbol` may be said now.
func any_holds(symbol: String, ctx: Dictionary) -> bool:
	return (symbols.get(symbol, []) as Array).any(func(f: Dictionary) -> bool: return _all_when(f.when, ctx))


# ---------------------------------------------------------------- public

## Realises `symbol` for `ctx` with a deterministic seed: expansion + transforms + sentence casing.
## opts: transforms (bool, default true), memory (DialogueMemory-like object for recent/town penalties).
## With a memory that knows what other mouths said today (DialogueMemory.shared_with_others) a line that would repeat one
## of their sentences is drawn again, REDRAWS times at most; the draw that repeats least is said and remembered.
## opts.or_silent: a line the speaker need not say is left out ("") rather than repeated.
func realise(symbol: String, ctx: Dictionary, seed: int, opts: Dictionary = {}) -> String:
	var mem: Object = opts.get("memory")
	if mem == null or not mem.has_method(&"shared_with_others"):
		return _realise_once(symbol, ctx, seed, opts)
	var me := int(_path(ctx, "speaker.id", 0))
	var names := _known_names(ctx)
	var best := ""
	var best_keys: Array = []
	var best_trail: Array = []
	var best_n := 1 << 30
	for k in REDRAWS:
		var trail: Array = []
		var line := _realise_once(symbol, ctx, seed + k * 0x51ED27, opts.merged({"trail": trail}, true))
		var keys := sentence_keys(line, names)
		var n := int(mem.call(&"shared_with_others", keys, me))
		if n < best_n:
			best = line
			best_keys = keys
			best_trail = trail
			best_n = n
		if best_n == 0:
			break
	if best_n > 0 and bool(opts.get("or_silent", false)):
		return ""
	for t: Array in best_trail:
		mem.call(&"note_fragment", String(t[0]), int(t[1]))
	mem.call(&"note_said", best_keys, me)
	return best


const REDRAWS := 6
const SENTENCE_MIN := 15             # shorter is a greeting or an "aye": anybody may say it
static var _re_gesture: RegEx = null
static var _re_stop: RegEx = null


## What the sentences of a line are remembered by: gestures left out, the names in `names` masked ("I like Harl." and
## "I like Odile." are one sentence), hashed. One of fewer than SENTENCE_MIN letters does not count.
static func sentence_keys(line: String, names: Array) -> Array:
	if _re_gesture == null:
		_re_stop = RegEx.create_from_string("([.!?]+[\"']?)\\s+")
		_re_gesture = RegEx.create_from_string("\\*[^*]*\\*")
	var out: Array = []
	for s: String in _re_stop.sub(_re_gesture.sub(line, "", true), "$1\n", true).split("\n", false):
		s = s.strip_edges()
		if s.length() < SENTENCE_MIN or not s.contains(" "):
			continue
		for nm: String in names:
			s = s.replace(nm, "~")
		out.append("%08x" % (s.to_lower().hash() & 0xFFFFFFFF))
	return out


func _realise_once(symbol: String, ctx: Dictionary, seed: int, opts: Dictionary) -> String:
	var rng := R.Local.new(seed)
	var out: Variant = expand(symbol, ctx, rng, {}, 0, opts)
	var line: String = out if out != null else ""
	line = _tidy(line)
	if bool(opts.get("transforms", true)) and line != "":
		line = _transforms(line, ctx, rng, opts)
	return _tidy(_sentence_case(_tidy(line)))


## Expands a template string (may contain #sym# and {vars}) for `ctx`.
func realise_text(text: String, ctx: Dictionary, seed: int, opts: Dictionary = {}) -> String:
	var rng := R.Local.new(seed)
	var out: Variant = _expand_text(text, ctx, rng, {}, 0, opts)
	var line: String = out if out != null else ""
	if bool(opts.get("transforms", false)) and line != "":
		line = _transforms(line, ctx, rng, opts)
	return _tidy(_sentence_case(_tidy(line)))


## Expands one symbol: picks a fragment by weight among those whose `when` holds, expands it; a fragment that needs
## a missing value is dropped and another picked. Returns null only if nothing at all can be produced.
func expand(symbol: String, ctx: Dictionary, rng: Object, bind: Dictionary, depth: int, opts: Dictionary = {}) -> Variant:
	if depth > MAX_DEPTH:
		return ""
	if not symbols.has(symbol):
		if not (symbol in missing_log):
			missing_log.append(symbol)
		return null
	var frags: Array = symbols[symbol]
	var cands: Array = []
	var weights: Array = []
	for i in frags.size():
		var f: Dictionary = frags[i]
		if not _all_when(f.when, ctx):
			continue
		# `conditioned_only` (top symbol only): skip the catch-all fragments, so a quirk tic is the speaker's own
		# ("*whistles a few bars*") and not the generic "*fidgets*" anyone could say (M2 "tell apart in 30 s").
		if depth == 0 and bool(opts.get("conditioned_only", false)) and (f.when as Array).is_empty():
			continue
		var w := fragment_weight(f, ctx, symbol, i, opts)
		if w <= 0.0:
			continue
		cands.append(i)
		weights.append(w)
	# A fragment the hearer heard today is left out while another fits (memory.heard_today; docs/cloud/x/VOICE.md).
	var mem_h: Object = opts.get("memory")
	if mem_h != null and mem_h.has_method(&"heard_today") and cands.size() > 1:
		var c2: Array = []
		var w2: Array = []
		for k0 in cands.size():
			if not bool(mem_h.call(&"heard_today", symbol, int(cands[k0]))):
				c2.append(cands[k0])
				w2.append(weights[k0])
		if c2.is_empty() and mem_h.has_method(&"oldest_of"):      # the pool is spent: what was heard longest ago
			var old: Array = mem_h.call(&"oldest_of", symbol, cands)
			for k1 in cands.size():
				if cands[k1] in old:
					c2.append(cands[k1])
					w2.append(weights[k1])
		if not c2.is_empty():
			cands = c2
			weights = w2
	var tries := 0
	while not cands.is_empty() and tries < 6:
		var k := _pick(weights, rng)
		var fi: int = cands[k]
		var out: Variant = _expand_text(frags[fi].t, ctx, rng, bind.duplicate(), depth + 1, opts)
		if out != null:
			var mem: Object = opts.get("memory")
			if opts.has("trail"):
				(opts["trail"] as Array).append([symbol, fi])      # realise() notes them once the line is said
			elif mem != null and mem.has_method("note_fragment"):
				mem.note_fragment(symbol, fi)
			opts["last_fragment"] = [symbol, fi]
			return out
		cands.remove_at(k)
		weights.remove_at(k)
		tries += 1
	# Fallback (voice.json empty_symbol_fallback): first fragment without `when`, missing values softened.
	for f: Dictionary in frags:
		if (f.when as Array).is_empty():
			var o2: Variant = _expand_text(f.t, ctx, rng, bind.duplicate(), depth + 1, opts.merged({"soft": true}))
			return o2 if o2 != null else ""
	return ""


## Weight of a fragment for this speaker/place (voice.json): w × Π tag multipliers, variety-flattened, penalised
## if recently heard. Exposed so tests can measure trait-driven differences directly.
const _TIME_OPENERS := {"morning": ["dawn", "morning"], "good morning": ["dawn", "morning"],
	"afternoon": ["noon", "afternoon"], "good afternoon": ["noon", "afternoon"],
	"evening": ["dusk", "evening", "night"], "good evening": ["dusk", "evening", "night"]}


## A fragment that opens with a time-of-day greeting ("Morning.") but has no `when` is only said at that time
## (guards a few unconditioned data lines; returns false to drop it).
func _time_ok(f: Dictionary, ctx: Dictionary) -> bool:
	if f.get("when") != null and not (f.when is Array and (f.when as Array).is_empty()):
		return true
	var t := String(f.t).to_lower()
	var now := String(_path(ctx, "place.time", ""))
	if now == "":
		return true
	for k: String in _TIME_OPENERS:
		if t.begins_with(k) and t.length() > k.length() and t[k.length()] in [".", "!", ",", " "]:
			if k == "evening" and t.begins_with("evening star"):
				continue
			return now in _TIME_OPENERS[k]
	return true


func fragment_weight(f: Dictionary, ctx: Dictionary, symbol: String = "", index: int = -1, opts: Dictionary = {}) -> float:
	if not _time_ok(f, ctx):
		return 0.0
	var w: float = f.w
	for tg in f.tags:
		w *= tag_mult(String(tg), ctx)
		if w <= 0.0:
			return 0.0
	var v := float(_path(ctx, "knob.dialogue.variety", 1.0))
	w = pow(w, 1.0 / (0.5 + v))
	var mem: Object = opts.get("memory")
	if mem != null and symbol != "" and mem.has_method("penalty"):
		w *= float(mem.penalty(symbol, index, ctx))
	var minw := float(voice.get("selection", {}).get("min_weight", 0.02))
	return maxf(w, minw)


## Product of every voice multiplier that applies to `tag` for this context.
func tag_mult(tag: String, ctx: Dictionary) -> float:
	var m := 1.0
	var tm: Dictionary = voice.get("trait_multipliers", {})
	var thr := int(voice.get("selection", {}).get("trait_threshold", 20))
	for pole: String in tm:
		var mm: Dictionary = tm[pole]
		if not mm.has(tag):
			continue
		var s := int(pole_value(ctx, pole))
		if s >= thr:
			m *= 1.0 + (float(mm[tag]) - 1.0) * (s / 100.0)
	for band: Dictionary in voice.get("mood_bands", []):
		if eval_pred(String(band.when), ctx):
			m *= float((band.mult as Dictionary).get(tag, 1.0))
			break
	var ob: Array = voice.get("opinion_bands", [])
	for band: Dictionary in _ordered_opinion_bands(ob):
		if eval_pred(String(band.when), ctx):
			m *= float((band.mult as Dictionary).get(tag, 1.0))
			break
	var role := String(_path(ctx, "speaker.role", ""))
	var rm: Dictionary = voice.get("role_multipliers", {}).get(role, {})
	if rm.has(tag):
		m *= float(rm[tag])
	for pm: Dictionary in voice.get("place_multipliers", []):
		if eval_pred(String(pm.when), ctx):
			m *= float((pm.mult as Dictionary).get(tag, 1.0))
	if tag == "whimsy":
		m *= float(_path(ctx, "knob.content.whimsy", 1.0))
	if tag == "gore_low" or tag == "gore_full":
		var g := String(_path(ctx, "knob.content.gore", "low"))
		m *= float(voice.get("knob_multipliers", {}).get("content.gore", {}).get(g, {}).get(tag, 1.0))
	if tag == "chatty":
		var vb := String(_path(ctx, "knob.dialogue.verbosity", "normal"))
		m *= float(voice.get("knob_multipliers", {}).get("dialogue.verbosity", {}).get(vb, {}).get("chatty", 1.0))
	return m


func _ordered_opinion_bands(ob: Array) -> Array:
	# hostile before wary, adoring before friendly (first match wins)
	var order := {"hostile": 0, "adoring": 1, "wary": 2, "friendly": 3}
	var a := ob.duplicate()
	a.sort_custom(func(x, y): return int(order.get(x.get("id", ""), 9)) < int(order.get(y.get("id", ""), 9)))
	return a


func verbosity_keep(ctx: Dictionary) -> float:
	var vb := String(_path(ctx, "knob.dialogue.verbosity", "normal"))
	return float(voice.get("knob_multipliers", {}).get("dialogue.verbosity", {}).get(vb, {}).get("verbosity_keep", 0.5))


# ---------------------------------------------------------------- expansion

func _expand_text(text: String, ctx: Dictionary, rng: Object, bind: Dictionary, depth: int, opts: Dictionary) -> Variant:
	var t := HomeCast.told(text).replace("##", "\u0001")
	# 1. bindings [key:#sym#]
	for m in _re_bind.search_all(t):
		var v: Variant = expand(m.get_string(2), ctx, rng, bind, depth, opts)
		if v == null:
			return null
		bind[m.get_string(1)] = v
	t = _re_bind.sub(t, "", true)
	# 2. optional clauses (?text?)
	var keep := verbosity_keep(ctx)
	var out := ""
	var last := 0
	for m in _re_opt.search_all(t):
		out += t.substr(last, m.get_start() - last)
		if rng.unit() < keep:
			out += m.get_string(1)
		last = m.get_end()
	out += t.substr(last)
	t = out
	# 3. symbols #sym.mods#
	out = ""
	last = 0
	for m in _re_sym.search_all(t):
		out += t.substr(last, m.get_start() - last)
		var r: Variant = _expand_ref(m.get_string(1), ctx, rng, bind, depth, opts)
		if r == null:
			return null
		out += r
		last = m.get_end()
	out += t.substr(last)
	t = out
	# 4. variables {path|form.mods}
	out = ""
	last = 0
	for m in _re_var.search_all(t):
		out += t.substr(last, m.get_start() - last)
		var r2: Variant = _render_var(m.get_string(1), m.get_string(2), ctx, rng)
		if r2 == null:
			if bool(opts.get("soft", false)):
				r2 = _soft_value(m.get_string(1))
			else:
				return null
		out += r2
		last = m.get_end()
	out += t.substr(last)
	return out.replace("\u0001", "#")


func _expand_ref(ref: String, ctx: Dictionary, rng: Object, bind: Dictionary, depth: int, opts: Dictionary) -> Variant:
	var parts := ref.split(".")
	var mods: Array = []
	var name := ref
	# longest prefix that is a symbol or a binding; the rest are modifiers
	for i in range(parts.size(), 0, -1):
		var cand := ".".join(parts.slice(0, i))
		if symbols.has(cand) or bind.has(cand):
			name = cand
			mods = Array(parts.slice(i))
			break
	var v: Variant
	if bind.has(name):
		v = bind[name]
	else:
		v = expand(name, ctx, rng, bind, depth, opts)
	if v == null:
		return null
	return _apply_mods(String(v), mods)


func _render_var(path: String, form_mods: String, ctx: Dictionary, rng: Object) -> Variant:
	path = path.strip_edges()
	var form := ""
	var mods: Array = []
	if form_mods != "":
		var fp := form_mods.split(".")
		if fp[0] in FORMS:
			form = fp[0]
			mods = Array(fp.slice(1))
		else:
			mods = Array(fp)
	var v: Variant = _path(ctx, path, null)
	if v == null:
		return null
	var s := lex_render(v, form, rng)
	if s == "" and not (v is String and String(v) == ""):
		return null
	return _apply_mods(s, mods)


## Renders a value: theme tokens go through the lexicon (form, default noun); numbers print as integers.
func lex_render(v: Variant, form: String, rng: Object) -> String:
	if v is bool:
		return "yes" if v else "no"
	if v is int:
		return str(v)
	if v is float:
		return str(int(round(v)))
	if v is Array:
		return ", ".join(v.map(func(x): return lex_render(x, form, rng)))
	var s := String(v)
	if s.begins_with("job.") and "/" in s:       # a trade: the job's own word, else the role's (DialogueContext speaker.trade)
		s = s.get_slice("/", 0) if _lex_index.has(s.get_slice("/", 0)) else s.get_slice("/", 1)
	if _lex_index.has(s):
		var e: Variant = _lex_index[s]
		var lst: Variant = null
		if e is Array:
			lst = e
			if form == "plural":
				return _plural(String(_pick_list(e, rng)))
		elif e is Dictionary:
			var f := form if form != "" else "noun"
			if (e as Dictionary).has(f):
				lst = e[f]
			elif f == "plural" and (e as Dictionary).has("noun"):
				return _plural(String(_pick_list(e.noun, rng)))
			elif (e as Dictionary).has("noun"):
				lst = e.noun
			elif (e as Dictionary).has("adj"):
				lst = e.adj
			else:
				for k in e:
					lst = e[k]
					break
		if lst is Array and not (lst as Array).is_empty():
			return String(_pick_list(lst, rng))
		if lst is String:
			return lst
	if s.begins_with("deed.") or s.begins_with("event.") or s.begins_with("role."):
		return s.get_slice(".", 1).to_lower()
	return s


func _pick_list(a: Array, rng: Object) -> Variant:
	return a[rng.below(a.size())] if a.size() > 0 else ""


func _soft_value(path: String) -> String:
	if path.ends_with("place") or path.ends_with("settlement"):
		return "these parts"
	if path.ends_with("item") or path.ends_with("good") or path.ends_with("thing"):
		return "the goods"
	if path.ends_with("address"):
		return "friend"
	return "someone"


func _apply_mods(s: String, mods: Array) -> String:
	for m in mods:
		match String(m):
			"cap":
				s = _sentence_case(s)
			"capall":
				s = s.capitalize()
			"lower":
				s = s.to_lower()
			"a":
				s = _article(s) + " " + s
			"s":
				s = _plural(s)
			"pos":
				s = s + ("'" if s.ends_with("s") else "'s")
			"ed":
				s = s + ("d" if s.ends_with("e") else "ed")
	return s


func _article(s: String) -> String:
	var low := s.to_lower()
	var art: Dictionary = lexicon.get("articles", {})
	for ex in art.get("a_exceptions", []):
		if low.begins_with(String(ex)):
			return "a"
	for an in art.get("an_before", ["a", "e", "i", "o", "u"]):
		if low.begins_with(String(an)):
			return "an"
	return "a"


func _plural(s: String) -> String:
	var irr: Dictionary = lexicon.get("plural_irregular", {})
	if irr.has(s):
		return irr[s]
	for rule in lexicon.get("plural_rules", []):
		var re := RegEx.new()
		re.compile(String(rule[0]))
		if re.search(s) != null:
			if rule[1] != null:
				var re2 := RegEx.new()
				re2.compile(String(rule[1]))
				if re2.search(s) == null:
					continue
			if String(rule[0]) == "y$":
				return s.substr(0, s.length() - 1) + String(rule[2])
			if String(rule[0]) == "f$":
				return s.substr(0, s.length() - 1) + String(rule[2])
			if String(rule[0]) == "fe$":
				return s.substr(0, s.length() - 2) + String(rule[2])
			return s + String(rule[2])
	return s + "s"


static func _pick(weights: Array, rng: Object) -> int:
	var tot := 0.0
	for w in weights:
		tot += float(w)
	var r: float = rng.unit() * tot
	var acc := 0.0
	for i in weights.size():
		acc += float(weights[i])
		if r < acc:
			return i
	return weights.size() - 1


# ---------------------------------------------------------------- predicates and paths

func _all_when(preds: Array, ctx: Dictionary) -> bool:
	for p in preds:
		if not eval_pred(String(p), ctx):
			return false
	return true


## The predicate language of context.json: "<lhs> <op> <rhs>", "<flag>", "!<flag>", "has:<set>:<value>", plus
## "a and b" / "a or b" (used by bark and attitude data). Unknown paths are false.
func eval_pred(p: String, ctx: Dictionary) -> bool:
	p = HomeCast.told(p.strip_edges())
	if p == "" or p == "true":
		return true
	if p == "false":
		return false
	if " or " in p:
		for part in p.split(" or "):
			if eval_pred(part, ctx):
				return true
		return false
	if " and " in p:
		for part in p.split(" and "):
			if not eval_pred(part, ctx):
				return false
		return true
	if p.begins_with("!"):
		return not _truthy(_path(ctx, p.substr(1), null))
	if p.begins_with("has:"):
		var rest := p.substr(4)
		var c := rest.find(":")
		if c < 0:
			return false
		var set_v: Variant = _path(ctx, rest.substr(0, c), null)
		var want := rest.substr(c + 1)
		if set_v is Array:
			for x in set_v:
				if String(x) == want:
					return true
		elif set_v is Dictionary:
			return (set_v as Dictionary).has(want)
		return false
	for op in [" in ", ">=", "<=", "==", "!=", ">", "<"]:
		var i := p.find(op)
		if i > 0:
			var lhs := p.substr(0, i).strip_edges()
			var rhs := p.substr(i + op.length()).strip_edges()
			var lv: Variant = _lhs(ctx, lhs)
			if lv == null:
				return false
			return _compare(lv, op.strip_edges(), rhs)
	return _truthy(_lhs(ctx, p))


func _lhs(ctx: Dictionary, lhs: String) -> Variant:
	if lhs in POLES:
		return pole_value(ctx, lhs)
	if lhs == "opinion":
		return _path(ctx, "rel.opinion", 0)
	if lhs == "mood":
		return _path(ctx, "speaker.mood", 0)
	if lhs == "familiarity":
		return _path(ctx, "rel.familiarity", 0)
	return _path(ctx, lhs, null)


func _compare(lv: Variant, op: String, rhs: String) -> bool:
	if op == "in":
		var items: Array = []
		for x in rhs.trim_prefix("[").trim_suffix("]").split(","):
			items.append(x.strip_edges())
		if lv is Array:
			for a in lv:
				if String(a) in items:
					return true
			return false
		return String(lv) in items
	var ln: Variant = _num(lv)
	var rn: Variant = _num(rhs)
	if ln == null or rn == null:
		if ENUM_ORDER.has(String(lv)) and ENUM_ORDER.has(rhs):
			ln = ENUM_ORDER[String(lv)]
			rn = ENUM_ORDER[rhs]
		else:
			match op:
				"==":
					return String(lv) == rhs
				"!=":
					return String(lv) != rhs
			return false
	match op:
		">=":
			return float(ln) >= float(rn)
		"<=":
			return float(ln) <= float(rn)
		">":
			return float(ln) > float(rn)
		"<":
			return float(ln) < float(rn)
		"==":
			return is_equal_approx(float(ln), float(rn))
		"!=":
			return not is_equal_approx(float(ln), float(rn))
	return false


static func _num(v: Variant) -> Variant:
	if v is int or v is float:
		return float(v)
	if v is bool:
		return 1.0 if v else 0.0
	var s := String(v)
	if s.is_valid_float() or s.is_valid_int():
		return s.to_float()
	return null


static func _truthy(v: Variant) -> bool:
	if v == null:
		return false
	if v is bool:
		return v
	if v is int or v is float:
		return float(v) != 0.0
	if v is Array:
		return not (v as Array).is_empty()
	if v is Dictionary:
		return not (v as Dictionary).is_empty()
	return String(v) != ""


## Trait pole strength (positive pole = t, negative = −t) of the speaker.
func pole_value(ctx: Dictionary, pole: String) -> int:
	var tr: Variant = _path(ctx, "speaker.traits", null)
	if tr == null:
		return 0
	var idx := POLES.find(pole)
	if idx < 0:
		return 0
	var t := int(tr[idx / 2])
	return t if idx % 2 == 0 else -t


## Dotted path lookup; knob paths (content.*, dialogue.*) are read from ctx.knob.
static func _path(ctx: Dictionary, path: String, fallback: Variant) -> Variant:
	if path.begins_with("content.") or path.begins_with("dialogue."):
		var kn: Dictionary = ctx.get("knob", {})
		return kn.get(path, fallback)
	if path.begins_with("knob."):
		var kn2: Dictionary = ctx.get("knob", {})
		return kn2.get(path.substr(5), fallback)
	var cur: Variant = ctx
	var parts := path.split(".")
	var i := 0
	while i < parts.size():
		if not (cur is Dictionary):
			return fallback
		var d: Dictionary = cur
		# keys may themselves contain dots ("household.size", "morph.soot", "fire.active")
		var found := false
		for j in range(parts.size(), i, -1):
			var key := ".".join(parts.slice(i, j))
			if d.has(key):
				cur = d[key]
				i = j
				found = true
				break
		if not found:
			return fallback
	return fallback if cur == null else cur


func get_path(ctx: Dictionary, path: String, fallback: Variant = null) -> Variant:
	return _path(ctx, path, fallback)


# ---------------------------------------------------------------- transforms

func _transforms(line: String, ctx: Dictionary, rng: Object, opts: Dictionary) -> String:
	var list: Array = voice.get("transforms", {}).get("list", [])
	var tics := float(_path(ctx, "knob.dialogue.quirk_tics", 1.0))
	var child := String(_path(ctx, "speaker.age_band", "")) == "child"
	var names: Array = []
	var names_loaded := false
	var opened := false
	var sub := {}                      # an oath or an aside is remembered like any other line
	for ok: String in ["memory", "trail"]:
		if opts.has(ok):
			sub[ok] = opts[ok]
	for tr: Dictionary in list:
		var id := String(tr.id)
		if id == "quirk_tic" and not bool(opts.get("quirk_tics", true)):
			continue
		if id == "address_tag" and not bool(opts.get("address", true)):
			continue
		if bool(opts.get("bare", false)) and String(tr.op) in ["prefix", "suffix", "interject", "address", "quirk_interject"]:
			continue                    # a cry is the cry alone: nothing before it and nothing after it
		if child and String(tr.op) in ["prefix", "suffix", "interject"] and id != "child_wonder":
			continue                    # nor does a child swear by heaven or say that he supposes
		if not eval_pred(String(tr.when), ctx):
			continue
		if tr.has("unless") and eval_pred(String(tr.unless), ctx):
			continue
		var fronted := String(tr.op) in ["prefix", "interject"]
		if fronted and opened:
			continue                    # one way into a sentence is enough ("Let us be sensible. Straight answer: ...")
		var ch := float(tr.get("chance", 1.0))
		if tr.has("scale_by"):
			ch *= clampf(pole_value(ctx, String(tr.scale_by)) / 100.0, 0.0, 1.0)
		if tr.has("scale_knob"):
			ch *= tics
		if rng.unit() >= ch:
			continue
		opened = opened or fronted
		var sym := String(tr.get("symbol", ""))
		match String(tr.op):
			"prefix":
				var p: Variant = expand(sym, ctx, rng, {}, 1, sub)
				if p != null and String(p) != "":
					if not names_loaded:
						names = _known_names(ctx)
						names_loaded = true
					line = _join_prefix(String(p), line, names)
			"suffix":
				var sfx: Variant = expand(sym, ctx, rng, {}, 1, sub)
				if sfx != null and String(sfx) != "":
					line = _append_clause(line, String(sfx))
			"interject":
				var it: Variant = expand(sym, ctx, rng, {}, 1, sub)
				if it != null and String(it) != "":
					if not names_loaded:
						names = _known_names(ctx)
						names_loaded = true
					line = _join_prefix(String(it), line, names)
			"stutter_first_word":
				var w := line.get_slice(" ", 0)
				if w.length() > 1 and w[0].to_upper() != w[0].to_lower():
					line = w[0] + "-" + line
			"end_ellipsis":
				line = line.rstrip(".!?") + "..."
			"end_exclaim":
				if line.ends_with(".") and not line.ends_with("..."):
					line = line.substr(0, line.length() - 1) + "!"
			"slur":
				line = line.replace("ss", "sh").replace("s ", "sh ")
				var hic: Variant = expand(sym, ctx, rng, {}, 1, sub)
				if hic != null:
					var sp := line.find(" ", line.length() / 2)
					if sp > 0:
						line = line.substr(0, sp) + " " + String(hic) + line.substr(sp)
			"address":
				var addr := String(_path(ctx, "listener.address", ""))
				if addr != "" and not (addr.to_lower() in line.to_lower()):
					if rng.unit() < 0.5:
						if not names_loaded:
							names = _known_names(ctx)
							names_loaded = true
						line = _sentence_case(addr) + ", " + _lower_first(line, names)
					else:
						var core := line.rstrip(".!?")
						var tail := line.substr(core.length())
						line = core + ", " + addr + (tail if tail != "" else ".")
			"quirk_interject":
				var q: Variant = expand("quirk.tic", ctx, rng, {}, 1, sub)
				if q != null and String(q) != "":
					line = _append_clause(line, String(q))
	return line


static func _known_names(ctx: Dictionary) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	var add_val := func(v: Variant) -> void:
		if not (v is String or v is StringName):
			return
		var s := String(v).strip_edges()
		if s.is_empty():
			return
		if s[0] != s[0].to_upper() or s[0] == s[0].to_lower():
			return
		if not seen.has(s):
			seen[s] = true
			out.append(s)
		var sp := s.find(" ")
		if sp > 0:
			var first := s.substr(0, sp)
			if not (first in _NON_NAME_FIRST) and not seen.has(first):
				seen[first] = true
				out.append(first)
	for path: String in NAME_PATHS:
		add_val.call(_path(ctx, path, null))
	if ctx.has("names") and ctx["names"] is Array:
		for nm in ctx["names"]:
			add_val.call(nm)
	for k in ctx:
		var ks := String(k)
		var val: Variant = ctx[k]
		if ks == "name" or ks.ends_with(".name") or ks.ends_with("_name") or ks == "first" or ks.ends_with(".first"):
			add_val.call(val)
		elif val is Dictionary:
			for subk in val:
				var sk := String(subk)
				if sk == "name" or sk.ends_with(".name") or sk.ends_with("_name") or sk == "first" or sk.ends_with(".first"):
					add_val.call(val[subk])
	return out


static func _is_word_char(c: String) -> bool:
	if c.is_empty():
		return false
	return c.to_upper() != c.to_lower() or (c >= "0" and c <= "9") or c == "_"


func _join_prefix(p: String, line: String, names: Array = []) -> String:
	p = p.strip_edges()
	if p.ends_with("..."):
		return p + " " + line
	if p.ends_with(".") or p.ends_with("!") or p.ends_with("?"):
		if p.ends_with(".") and line.begins_with("..."):
			return p + " " + line
		return p + " " + _sentence_case(line)
	if p.ends_with("-") or p.ends_with(":") or p.ends_with("*"):
		return p + " " + line
	if p.ends_with(",") or p.ends_with(" but") or p.ends_with("I suppose"):       # ("Forgive me, but Harl ...": no second comma)
		return p + " " + _lower_first(line, names)
	return p + ", " + _lower_first(line, names)


static func _lower_first(s: String, names: Array = []) -> String:
	if s.length() == 0:
		return s
	# Keep placeholders ({...name} / {path}) and the pronoun "I" untouched.
	if s[0] == "{":
		return s
	if s[0] == "I" and (s.length() == 1 or not _is_word_char(s[1])):
		return s
	# Keep known proper names (case-sensitive word-boundary match).
	for raw in names:
		var nm := String(raw).strip_edges()
		if nm.is_empty():
			continue
		if s.begins_with(nm) and (s.length() == nm.length() or not _is_word_char(s[nm.length()])):
			return s
		var sp := nm.find(" ")
		if sp > 0:
			var first := nm.substr(0, sp)
			if not (first in _NON_NAME_FIRST) and s.begins_with(first) and (s.length() == first.length() or not _is_word_char(s[first.length()])):
				return s
	# "Frey of Belimar": somebody the context does not name (a ruler who died, a chief in the news).
	var w := s.split(" ", false, 3)
	if w.size() >= 3 and w[1] == "of" and w[2][0] != w[2][0].to_lower() and not (w[0] in _NON_NAME_FIRST) and not (w[0].to_lower() in ["one", "all", "most", "some", "half", "none", "each", "out", "word", "news", "talk", "many", "few", "any", "both", "those", "never", "think", "speaking"]):
		return s
	return s[0].to_lower() + s.substr(1)


static func _end_punct(s: String) -> String:
	s = s.strip_edges()
	if s.ends_with(".") or s.ends_with("!") or s.ends_with("?") or s.ends_with("*") or s.ends_with("...") or s.ends_with("\""):
		return s
	return s + "."


## Appends a suffix or quirk tic after `_end_punct(line)`, preserving lowercase continuation when a
## period or trailing ellipsis meets a leading `"..."` (e.g. quirks.json `"...could murder a pint."`).
static func _append_clause(line: String, tail: String) -> String:
	var base := _end_punct(line)
	if base.ends_with(".") and tail.begins_with("..."):
		if base.ends_with("..."):
			var rest := tail.substr(3).strip_edges()
			return base if rest == "" else base + " " + rest
		return base + " " + tail
	return base + " " + _sentence_case(tail)


## Capitalises the first letter of the line (skipping leading spaces, *, ", ( and dots — pinned so
## standalone leading-ellipsis lines like "...tell" become "...Tell") and the first letter after any
## sentence-ending '.', '!' or '?' followed by a space (never after ellipses like "That's... kind.").
static func _sentence_case(s: String) -> String:
	var n := s.length()
	if n == 0:
		return s
	var i := 0
	while i < n and (s[i] == " " or s[i] == "*" or s[i] == "\"" or s[i] == "(" or s[i] == "."):
		i += 1
	if i < n:
		s = s.substr(0, i) + s[i].to_upper() + s.substr(i + 1)
	if not (". " in s or "! " in s or "? " in s):
		return s
	var j := 0
	while j < n - 1:
		var ch := s[j]
		var is_end := ch == "!" or ch == "?" or (ch == "." and not (j > 0 and s[j - 1] == ".") and not (j + 1 < n and s[j + 1] == "."))
		if is_end and s[j + 1] == " ":
			var k := j + 1
			while k < n and (s[k] == " " or s[k] == "*" or s[k] == "\"" or s[k] == "("):
				k += 1
			if k < n:
				s = s.substr(0, k) + s[k].to_upper() + s.substr(k + 1)
			j = k
			continue
		j += 1
	return s


static var _re_sp_punct: RegEx = null
static var _re_dot: RegEx = null


static func _tidy(s: String) -> String:
	if _re_sp_punct == null:
		_re_sp_punct = RegEx.create_from_string("[ ]+([,!?:;])")
		_re_dot = RegEx.create_from_string("[ ]+[.](?![.])")
	s = s.strip_edges()
	while "  " in s:
		s = s.replace("  ", " ")
	s = _re_sp_punct.sub(s, "$1", true)
	s = _re_dot.sub(s, ".", true)
	s = s.replace(",,", ",").replace(",.", ".").replace(":,", ":")
	while "... ..." in s:
		s = s.replace("... ...", "...")
	while "......" in s:
		s = s.replace("......", "...")
	while ". ..." in s:
		s = s.replace(". ...", "... ")
	while "  " in s:
		s = s.replace("  ", " ")
	s = s.strip_edges()
	for pair in [["!.", "!"], ["?.", "?"]]:
		var i := s.find(String(pair[0]))
		while i >= 0:
			if i + 2 < s.length() and s[i + 2] == ".":
				i = s.find(String(pair[0]), i + 3)
				continue
			s = s.substr(0, i) + String(pair[1]) + s.substr(i + 2)
			i = s.find(String(pair[0]), i + 1)
	return s

extends SceneTree
## Money has one name in every sentence (INBOX W, 2026-12-23): "1 copper", "96 coppers". VoiceWords.say puts it right in
## the last hand over a line; test_press_every_button (PB5) walks the windows.
##   MW1  every other form becomes the one, amounts untouched; what is no sum stays
##   MW2  said twice it is the same
##   MW3  the cards' filter, the string table, the notices' filter and the purse's words use it
##   MW4  planted: with the function taken out, MW1's rows fail
##   godot --headless --path game --script res://tests/ui/test_one_money_word.gd

const PlainWords := preload("res://ui/kit/plain_words.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")
const ROWS := {
	"Buy Cloth for 96 coin": "Buy Cloth for 96 coppers",
	"You buy cloth for 96 cp": "You buy cloth for 96 coppers",
	"200 copper": "200 coppers",
	"3 coppers": "3 coppers",
	"1 cp each": "1 copper each",
	"1 coppers": "1 copper",
	"+1,240 cp/mo (12 coins)": "+1,240 coppers/mo (12 coppers)",
	"Paid 5cp fine, 0 cp left.": "Paid 5 coppers fine, 0 coppers left.",
	"96.50 cp in Belorgard": "96.50 coppers in Belorgard",
	"The toll is 4 copper, for them. 7 copper in arrears": "The toll is 4 coppers, for them. 7 coppers in arrears",
	"3 copper pots and 2 coin boxes": "3 copper pots and 2 coin boxes",
	"copper pot still": "copper pot still",
	"[E] Rest (31 copper)": "[E] Rest (31 coppers)",
	"iron 4 · 12 cp": "iron 4 · 12 coppers",
}

var _fails := 0


func _ok(id: String, good: bool, what: String, detail := "") -> void:
	_fails += int(not good)
	print("%s %s %s%s" % ["PASS" if good else "FAIL", id, what, "  [" + detail + "]" if detail != "" else ""])


func _wrong(fn: Callable) -> Array:
	return ROWS.keys().filter(func(k: String) -> bool: return String(fn.call(k)) != String(ROWS[k])).map(func(k: String) -> String: return "%s -> %s" % [k, fn.call(k)])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var bad := _wrong(VoiceWords.say)
	_ok("MW1", bad.is_empty(), "every sum is named in the one word", str(bad))
	_ok("MW2", ROWS.values().all(func(t: String) -> bool: return VoiceWords.say(t) == t), "what is right already stays")
	var table: RefCounted = UiPanelModel.shared_strings()
	var via := [PlainWords.line("Costs 96 cp"), PlayerWords.our_names("Costs 96 coin"), table.call(&"tr_key", "plot.opt.win_pay", {"name": "Dain", "amount": 96}), VoiceWords.money(96)]
	_ok("MW3", via.all(func(t: String) -> bool: return t.contains("96 coppers")), "cards, notices, the string table and the purse say it alike", str(via))
	_ok("MW4", _wrong(func(t: String) -> String: return t).size() >= 9, "planted: without the function the rows fail")
	print("ONE MONEY WORD: %d failed" % _fails)
	quit(1 if _fails > 0 else 0)

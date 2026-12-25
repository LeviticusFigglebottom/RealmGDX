class_name TownHamlet
extends RefCounted
## Cloud MQ (docs/cloud/mq/HAMLETS.md): a hamlet whose matter is over asks more or less for its goods for a while (TownParts "hamlet").


func price_bp(_tl: Object, lv: Node, biz: Dictionary) -> int:
	var b := ValleyHamlets.book(lv)
	var bp := 0
	if b != null:
		for run: Dictionary in b.runs(int(lv.get(&"local_slot"))).values():
			if "s" + String(run["sid"]) == String(biz.get("sid", "")):
				bp += HamletBook.price_bp(run, ValleyHamlets.today(lv))
	return bp

class_name TownHamlet
extends RefCounted
## Cloud MQ (docs/cloud/mq/HAMLETS.md): a hamlet whose matter is over asks more or less for its goods for a while (TownParts "hamlet").


func price_bp(_tl: Object, lv: Node, biz: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var b := ValleyHamlets.book(lv)
	zzt = LoadTrace.zz(zzt, "town_hamlet.gd price_bp:8")
	var bp := 0
	zzt = LoadTrace.zz(zzt, "town_hamlet.gd price_bp:9")
	if b != null:
		for run: Dictionary in b.runs(int(lv.get(&"local_slot"))).values():
			if "s" + String(run["sid"]) == String(biz.get("sid", "")):
				bp += HamletBook.price_bp(run, ValleyHamlets.today(lv))
	zzt = LoadTrace.zz(zzt, "town_hamlet.gd price_bp:13")
	return bp

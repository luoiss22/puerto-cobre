class_name Prof
extends RefCounted
static var t := {}
static var c := {}
static func add(k: String, us: int) -> void:
	t[k] = t.get(k, 0) + us
	c[k] = c.get(k, 0) + 1
static func dump(ticks: int) -> void:
	var keys := t.keys(); keys.sort()
	for k in keys: print("PROF %-28s %8.3f ms/tick  calls/tick %.1f" % [k, t[k] / 1000.0 / ticks, float(c[k]) / ticks])
	t.clear(); c.clear()

extends Node
var frames := 0
var main: Node
var t := 0
var variant := ""
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--variant="): variant = a.substr(10)
	var t0 := Time.get_ticks_msec()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	print("LOAD ms ", Time.get_ticks_msec() - t0)
	t = Time.get_ticks_usec()
func _process(_d: float) -> void:
	frames += 1
	var now := Time.get_ticks_usec()
	if frames == 5:
		for v in variant.split(","):
			match v:
				"noproc_peds":
					for c in main.get_node("World").get_children():
						if c is Pedestrian: c.process_mode = Node.PROCESS_MODE_DISABLED
				"noproc_cars":
					for c in get_tree().get_nodes_in_group("driveable_cars"):
						if c != main.get_node("Car"): c.process_mode = Node.PROCESS_MODE_DISABLED
				"noproc_pickups":
					for c in get_tree().get_nodes_in_group("pickups"): c.process_mode = Node.PROCESS_MODE_DISABLED
				"noproc_hud": main.get_node("HUD").process_mode = Node.PROCESS_MODE_DISABLED
				"noproc_nav":
					for c in main.get_node("World").get_children():
						if c is CityNavigation: c.process_mode = Node.PROCESS_MODE_DISABLED
	if frames % 20 == 0: print("F %d frame_ms=%.2f proc_ms=%.1f phys_ms=%.1f nav_ms=%.1f" % [frames, (now - t) / 1000.0, Performance.get_monitor(Performance.TIME_PROCESS)*1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000, Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS)*1000])
	t = now
	if frames == 100: Prof.t.clear(); Prof.c.clear()
	if frames >= 200:
		Prof.dump(100)
		get_tree().quit()
var acc_us := 0
var n := 0
func _physics_process(_d: float) -> void:
	pass

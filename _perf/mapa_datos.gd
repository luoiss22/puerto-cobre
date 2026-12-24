extends Node
## Vuelca la tierra y las calles de las islas de siempre, sin la tierra nueva de Isla Plata, para dibujar
## propuestas a escala:  godot --headless --path . res://_perf/mapa_datos.tscn -- --out=carpeta
const CAJA := Rect2(-1800, -1000, 3400, 3000)
const PASO := 4.0


func _ready() -> void:
	CityGrid.prepare_terrain()
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var size := Vector2i(CAJA.size / PASO)
	var image := Image.create(size.x, size.y, false, Image.FORMAT_L8)
	var tapados := 0
	for y in size.y:
		for x in size.x:
			var p := CAJA.position + Vector2(x + 0.5, y + 0.5) * PASO
			var y0 := CityGrid.ground_y(p.x, p.y)
			var islote := Cardenillo.cached_y(p.x, p.y)
			if not is_nan(islote):
				if islote > Isla.SEA_Y and y0 < Isla.SEA_Y:
					tapados += 1
				y0 = maxf(y0, islote)
			var alto := 0.0 if GranPlata.contains(p) else clampf((y0 - Isla.SEA_Y) / 200.0, 0.0, 1.0)
			image.set_pixel(x, y, Color(alto, alto, alto))
	image.save_png(out + "/tierra.png")
	var calles := []
	for i in StreetPlan.segments.size():
		if i < GranPlata.tramos.x or i >= GranPlata.tramos.y:
			var e := StreetPlan.segments[i]
			calles.append([e.x, e.y, e.z, e.w, StreetPlan.half_widths[i]])
	FileAccess.open(out + "/calles.json", FileAccess.WRITE).store_string(JSON.stringify(calles))
	print("LISTO ", size, " puntos de Cardenillo que ground_y da como mar: ", tapados, " ", calles.size())
	get_tree().quit()

extends Node
## Superficie de cada isla en km², medida sobre el relieve que usa el juego:
##   godot --headless --path . res://_perf/superficies.tscn
## Tierra es lo que queda sobre el nivel del mar; el lago y el río de la presa cuentan aparte.
const PASO := 5.0
const CAJA := Rect2(-2000, -2100, 7800, 4700)


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	CityGrid.prepare_terrain()
	print("RELIEVE en ", (Time.get_ticks_msec() - t0) / 1000.0, " s")
	var w := int(CAJA.size.x / PASO)
	var h := int(CAJA.size.y / PASO)
	var clase := PackedByteArray()
	clase.resize(w * h)
	for j in h:
		for i in w:
			var p := CAJA.position + Vector2(i + 0.5, j + 0.5) * PASO
			if Presa.agua(p) > -INF:
				clase[j * w + i] = 2
			elif CityGrid.ground_y(p.x, p.y) > Isla.SEA_Y or StreetLayouts.DREN_SECO.has_point(p):
				clase[j * w + i] = 1
	# Cada mancha de tierra seguida es una isla
	var vista := PackedByteArray()
	vista.resize(w * h)
	var islas := []
	for inicio in w * h:
		if clase[inicio] == 0 or vista[inicio] != 0:
			continue
		var pila := PackedInt32Array([inicio])
		vista[inicio] = 1
		var tierra := 0
		var dulce := 0
		var lo := Vector2i(w, h)
		var hi := Vector2i.ZERO
		while not pila.is_empty():
			var k := pila[-1]
			pila.remove_at(pila.size() - 1)
			if clase[k] == 1:
				tierra += 1
			else:
				dulce += 1
			var c := Vector2i(k % w, k / w)
			lo = lo.min(c)
			hi = hi.max(c)
			for paso: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n := c + paso
				if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h:
					continue
				var m := n.y * w + n.x
				if clase[m] != 0 and vista[m] == 0:
					vista[m] = 1
					pila.append(m)
		if tierra * PASO * PASO < 3000.0:
			continue
		islas.append([tierra, dulce, CAJA.position + Vector2(lo) * PASO, CAJA.position + Vector2(hi + Vector2i.ONE) * PASO])
	islas.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for isla: Array in islas:
		var centro: Vector2 = (isla[2] + isla[3]) * 0.5
		print("ISLA %.3f km2 de tierra, %.3f de agua dulce, de %s a %s, centro %s" % [isla[0] * PASO * PASO / 1e6, isla[1] * PASO * PASO / 1e6, isla[2], isla[3], centro])
	get_tree().quit()

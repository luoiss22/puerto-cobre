extends RefCounted

## En el cruce con el autocinema confluyen las dos pendientes. Las celdas de
## dos metros de la acera toman el perfil longitudinal de la cuesta. Al ajustar
## el relieve antes de crear el suelo, la malla, la colisión y las puertas usan
## exactamente la misma altura. Se conserva el eje de ambas calles.
static func empalme(alturas: PackedFloat32Array, ancho: int, origen: Vector2, paso: float, linea: PackedVector2Array) -> void:
	if linea.size() < 2:
		return
	var eje := Curve2D.new()
	for v in linea:
		eje.add_point(v)
	var fuente := alturas.duplicate()
	for z in range(-568, -518, int(paso)):
		for x in range(-314, -244, int(paso)):
			var p := Vector2(x,z)
			var t := eje.get_closest_offset(p)
			var pie := eje.sample_baked(t)
			var d := pie.distance_to(p)
			var peso := (1.0 - smoothstep(7.8,12.0,d)) * smoothstep(1.3,4.6,d)
			peso *= smoothstep(-312.0,-300.0,p.x) * (1.0 - smoothstep(-263.0,-247.0,p.x))
			if peso < 0.001:
				continue
			var nivel := 0.0
			for i in range(-2,3):
				var q := (eje.sample_baked(t + i * paso) - origen) / paso
				var a := floori(q.x) + ancho * floori(q.y)
				var f := q - q.floor()
				var y := lerpf(lerpf(fuente[a],fuente[a+1],f.x),lerpf(fuente[a+ancho],fuente[a+ancho+1],f.x),f.y)
				nivel += y * (3 - absi(i)) / 9.0
			var celda := Vector2i((p-origen)/paso)
			var k := celda.x + ancho * celda.y
			alturas[k] = lerpf(fuente[k],nivel,peso)


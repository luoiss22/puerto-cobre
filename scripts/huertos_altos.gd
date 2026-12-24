extends RefCounted

## Huertos en los huecos entre los andadores y la explanada del mirador.
## Las copas comparten un lote por ladera. No hay colisión en las ramas.
static func plantar(m: ColonialMundo, plan: LotPlanner, cerro := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 14225 if cerro else 41404
	var g := KitBatch.new()
	g.sector_size = 384.0
	var sitios := [Vector2(-327,-261)] if cerro else [
		Vector2(-169,-496),Vector2(-144,-540),Vector2(-202,-595),Vector2(-175,-631),
		Vector2(-255,-603),Vector2(-62,-570),Vector2(-43,-498),Vector2(-125,-638)]
	var total := 0
	for sitio: Vector2 in sitios:
		var hechos := 0
		for intento in 164:
			var a := rng.randf()*TAU
			var d := rng.randf_range(11.0,32.0) if cerro else rng.randf_range(2.0,43.0)
			var p := sitio+Vector2.from_angle(a)*d
			if CityTerrain.normal_at(p.x,p.y).y<.77:
				continue
			var suelo := LotPlanner.rect_polygon(p, Vector2(3.1,3.1),a)
			if not plan.fits(suelo,2.45,1.5):
				continue
			plan.claim(suelo)
			var especie: String = ["fresno_4","fresno_5","fresno_4","tabachin_3","fresno_5"][intento%5]
			var talla := rng.randf_range(.68,1.07)
			var forma := Basis(Vector3.UP,a).scaled(Vector3.ONE*talla)
			var sitio_arbol := Transform3D(forma,CityGrid.lift(Vector3(p.x,0,p.y)))
			g.add(especie, KitBatch.settle(especie,sitio_arbol),Color.BLACK,true)
			hechos+=1
			total+=1
			if hechos>=(25 if cerro else 14):
				break
	if total>0:
		g.commit(m,246.0,256.0)
	print("Arbolado del mirador " if cerro else "Arbolado de andadores ",total)


## Viviendas cortas en los lotes intermedios frente a una vereda existente.
static func interiores(m: ColonialMundo, plan: LotPlanner, completar := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8742 if completar else 3811
	var estado := m._rng.state
	var contador := 0
	var ids := ["pc_alta_taller","pc_alta_neveria","g_lamina","pc_arqueria","pc_taller","pc_neveria"]
	# El segundo pase ocupa únicamente sobrantes tras situar los patios y su arbolado.
	# Se conserva el orden del generador compartido con el Valle.
	if completar:
		ids.append_array(["g_portalito", "g_teja", "g_hastial"])
	var intentos := 700 if completar else 160
	for camino: Array in Ensanche.CALLEJONES:
		var a: Vector2 = camino[0]
		var b: Vector2 = camino[1]
		var eje := (b-a).normalized()
		var en_tramo := 0
		for i in intentos:
			var frente := eje.orthogonal() * (-1.0 if i%2 else 1.0)
			var centro: Vector2
			if completar:
				centro = a.lerp(b, rng.randf_range(.03, .97)) - frente * rng.randf_range(6.7, 24.0)
			else:
				centro = a.lerp(b,rng.randf_range(.08,.92))-frente*rng.randf_range(8.0,18.0)
			var giro := atan2(frente.x,frente.y)
			var id: String = ids[rng.randi()%ids.size()]
			var tam := Colonial.planta(id)
			var lote := LotPlanner.rect_polygon(centro,tam+Vector2(.85,.82),giro)
			if not plan.fits(lote,2.4,2.0):
				continue
			var puerta := centro+frente*(tam.y*.5)
			var suelo := ColonialMundo._fondo(centro,tam,giro)
			var piso := CityGrid.ground_y(puerta.x,puerta.y)+.08
			if piso-suelo.x > 1.86 or suelo.y-piso>1.45 or not ColonialMundo.asienta(id,centro,giro):
				continue
			plan.claim(lote)
			m.edificio(id,centro,giro,"barrio",0.0,false,piso)
			contador+=1
			en_tramo+=1
			if en_tramo==4:
				break
	m._rng.state = estado
	print("Casas de patio " if completar else "Viviendas de los andadores ", contador)

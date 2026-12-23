extends RefCounted

## Se recorre la calle continua en metros. El frente puede cruzar una unión
## de dos segmentos, siempre que toda su planta libre la banqueta.
var m: ColonialMundo
var plan: LotPlanner
var cantidad := 0
var _cubiertas := {}

func _init(mundo: ColonialMundo, planner: LotPlanner) -> void:
	m = mundo
	plan = planner


func canada() -> void:
	var modelos := ["pc_neveria", "pc_taller", "pc_reloj", "pc_arqueria", "g_mirador", "g_tienda"]
	_recorre("Calle del Agua", modelos, Rect2(-160, -529, 92, 62), "canada", 0.8)
	_recorre("Calle del Agua", modelos, Rect2(-160, -646, 95, 116), "canada", 2.6)
	_recorre("Calle Alta", ["pc_arqueria", "g_mural", "pc_neveria", "g_patio", "pc_taller", "g_terrazas"], Rect2(-260, -675, 72, 221), "barrio", 2.1)
	_recorre("Cuesta de San Roque", ["pc_reloj", "pc_neveria", "g_curva", "pc_taller", "g_patio"], Rect2(-340, -590, 112, 89), "centro", 1.8)
	_recorre("Calle de la Loma", ["pc_taller", "g_portalito", "pc_arqueria", "g_patio"], Rect2(-120, -603, 165, 113), "canada", 2.4)
	print("Frentes de La Cañada ", cantidad)


func pueblo() -> void:
	var mezcla := ["pc_arqueria", "pc_neveria", "pc_taller", "pc_reloj"]
	for calle: String in ["Calle del Río", "Calle Hidalgo", "Calle de la Parroquia"]:
		_recorre(calle, mezcla, Rect2(-563, 96, 91, 100), "plaza", 2.2)
	print("Frentes del Pueblo ", cantidad)


func costa() -> void:
	var mezcla := ["pc_posada", "pc_palmar", "pc_lonja", "pc_palmar"]
	_recorre("Camino a la Playa", mezcla, Rect2(-764, 321, 105, 49), "malecon", 5.0)
	print("Frentes de playa ", cantidad)


func valle() -> void:
	var mezcla := ["pc_horno", "pc_casona", "adobe_ele", "pc_horno", "quinta"]
	_recorre("Camino del Sur", mezcla, Rect2(-634, 242, 162, 102), "loma", 16.5)
	_recorre("Camino de la Hacienda", mezcla, Rect2(-549, -40, 86, 83), "loma", 12.0)
	_recorre("Carretera Panorámica", mezcla, Rect2(-688, 118, 110, 97), "loma", 15.0)
	var estado := m._rng.state
	_caserios()
	preload("res://scripts/patios_ensanche.gd").huerta(m, plan)
	m._rng.state = estado
	print("Frentes de campo ", cantidad)


## Caseríos detrás de los caminos. Las reservas del campo ya incluyen
## invernaderos, acequias, hacienda y los lotes de la playa.
func _caserios() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3024
	var grupos := [Vector2(-560, 299), Vector2(-597, 326), Vector2(-522, 344),
		Vector2(-656, 303), Vector2(-572, 82), Vector2(-524, 35), Vector2(-591, 141)]
	var casas := ["pc_horno", "pc_casona", "adobe_chica", "teja_corredor", "quinta"]
	for origen: Vector2 in grupos:
		var puestos := 0
		for k in 38:
			var p := origen + Vector2.from_angle(k * 2.4) * sqrt(k) * 4.9
			var calle := StreetPlan.nearest_street(p, 52.0)
			if calle[0] == -1 or Ensanche.PUEBLO.grow(9.0).has_point(p) or p.y > 356.0:
				continue
			var vista: Vector2 = calle[2] - p
			var id: String = casas[rng.randi_range(0, casas.size() - 1)]
			if _poner(id, p, atan2(vista.x, vista.y), "loma"):
				puestos += 1
				if puestos == 3:
					break


func _recorre(calle: String, modelos: Array, zona: Rect2, color: String, hueco: float) -> void:
	var curva := Curve2D.new()
	for p: Vector2 in Ensanche.calles[calle]:
		curva.add_point(p)
	var largo := curva.get_baked_length()
	var estado := m._rng.state
	var rotulo := m._nombre
	for lado: float in [-1.0, 1.0]:
		var t := 4.0
		var turno := 0 if lado < 0.0 else 2
		while t < largo - 3.0:
			var eje := curva.sample_baked(t)
			var tangente := (curva.sample_baked(t + 3.0) - curva.sample_baked(t - 3.0)).normalized()
			var normal := Vector2(-tangente.y, tangente.x) * lado
			var avance := 1.3
			if zona.has_point(eje):
				for i in modelos.size():
					var indice := (turno + i) % modelos.size()
					var id: String = modelos[indice]
					var tam := Colonial.planta(id)
					var ancho := StreetPlan.ANGOSTA if color == "plaza" else StreetPlan.CALLE
					var centro := eje + normal * (ancho + 2.58 + tam.y * 0.5)
					if color == "malecon" and (cantidad >= 5 or centro.y > 348.0):
						continue
					if _poner(id, centro, atan2(-normal.x, -normal.y), color):
						turno = (indice + 1) % modelos.size()
						avance = tam.x * 0.5 + 2.4 + hueco
						break
			t += avance
	m._rng.state = estado
	m._nombre = rotulo


func _poner(id: String, centro: Vector2, giro: float, color: String) -> bool:
	var tam := Colonial.planta(id)
	var lote := LotPlanner.rect_polygon(centro, tam + Vector2(0.68, 0.42), giro)
	if not plan.fits(lote, 2.05, 0.5) or not ColonialMundo.asienta(id, centro, giro):
		return false
	var frente := centro + Vector2(sin(giro), cos(giro)) * tam.y * 0.5
	var rural := color in ["malecon", "loma"]
	var base := CityGrid.ground_y(frente.x, frente.y) + (0.05 if rural else 0.17)
	var suelo := ColonialMundo._fondo(centro, tam, giro)
	if rural and (Ensanche.shore(centro) < 26.0 or suelo.y - base > 1.33 or base - suelo.x > 1.5):
		return false
	if suelo.y - base > 1.75 or base - suelo.x > 2.85:
		return false
	var modelo := id
	if id in ["pc_neveria","pc_taller","pc_arqueria","pc_reloj"]:
		var limite := 41.0 if id == "pc_reloj" else 25.0 if id == "pc_arqueria" else 16.0
		var alta := true
		for vecino: Vector2 in _cubiertas.get(id, []):
			if vecino.distance_to(centro) < limite:
				alta = false
				break
		if alta:
			if not _cubiertas.has(id):
				_cubiertas[id] = []
			_cubiertas[id].append(centro)
			modelo = id.replace("pc_", "pc_alta_")
	m.edificio(modelo, centro, giro, color, 0.0, false, base)
	if id == "pc_lonja":
		var letras: GeoBatch = m._letras[Vector2i((centro / ColonialMundo.SECTOR).floor())]
		var pared := Transform3D(Basis(Vector3.UP, giro + PI * 0.5), Vector3(centro.x, base, centro.y))
		var lado := pared.translated_local(Vector3(0.66, 2.79, tam.x * 0.5 + 0.06))
		letras.box(Vector3(4.28, 0.62, 0.12), lado, letras.material(Color("235453")))
		letras.text("LA LONJA", 0.45, 0.02, lado.translated_local(Vector3(0, 0, 0.07)), letras.material(Color("f6e7c4")))
	if id in ["pc_neveria", "pc_taller"]:
		var g: GeoBatch = m._letras[Vector2i((centro / ColonialMundo.SECTOR).floor())]
		var texto: String = ["NIEVES LUZ", "LA ESPIGA", "CAFÉ NUBE"][cantidad % 3] if id == "pc_neveria" else ["SASTRERÍA", "CALZADO", "PAPELERÍA"][cantidad % 3]
		var tablero := Transform3D(Basis(Vector3.UP, giro), Vector3(frente.x, base + 3.02, frente.y))
		g.text(texto, 0.31, 0.015, tablero.translated_local(Vector3(0, 0, 0.195)), g.material(Color("ffe9ba")))
	plan.claim(lote)
	cantidad += 1
	return true

static func calle_corta(p: Vector2) -> bool:
	return Ensanche.enabled and (Rect2(-352, -742, 424, 318).has_point(p) or Ensanche.PUEBLO.has_point(p))
